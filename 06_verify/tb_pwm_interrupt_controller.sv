
`timescale 1ns/1ps

module interrupt_controller_test #(
    parameter N_CH = 8
)(
    output logic done
);
    localparam IRQ_W = 2 * N_CH;
    localparam RANDOM_TESTS = 1000;
    logic clk;
    logic rst_n;
    logic [N_CH-1:0] done_event;
    logic [N_CH-1:0] config_error_event;
    logic [IRQ_W-1:0] irq_enable;
    logic [IRQ_W-1:0] irq_eoi;
    logic [IRQ_W-1:0] irq_status;
    logic irq;
    logic [IRQ_W-1:0] expected_status;
    logic [IRQ_W-1:0] single_bit;
    logic [IRQ_W-1:0] alternate_mask;
    logic [IRQ_W-1:0] random_events;
    logic [IRQ_W-1:0] random_eoi;
    logic [IRQ_W-1:0] random_enable;
    bit initialized;
    int cycle_count;

    pwm_interrupt_controller #(
        .N_CH(N_CH)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .done_event(done_event),
        .config_error_event(config_error_event),
        .irq_enable(irq_enable),
        .irq_eoi(irq_eoi),
        .irq_status(irq_status),
        .irq(irq)
    );

    // Check actual outputs against expected outputs
    task automatic check_outputs(input string stage);
        logic expected_irq;
        expected_irq = 0;
        for (int i = 0; i < IRQ_W; i++) begin
            if (expected_status[i] && irq_enable[i])
                expected_irq = 1;
        end
        if (irq_status !== expected_status) begin
            $fatal(1,
                "FAIL STATUS: N_CH=%0d Cycle=%0d Stage=%s Expected=%b Actual=%b",
                N_CH, cycle_count, stage,
                expected_status, irq_status);
        end
        if (irq !== expected_irq) begin
            $fatal(1,
                "FAIL IRQ: N_CH=%0d Cycle=%0d Stage=%s Expected=%b Actual=%b",
                N_CH, cycle_count, stage,
                expected_irq, irq);
        end
    endtask

    // Apply inputs and execute one clock cycle
    task automatic run_cycle(
        input logic reset_value,
        input logic [IRQ_W-1:0] events,
        input logic [IRQ_W-1:0] eoi_mask,
        input logic [IRQ_W-1:0] enable_mask
    );
        cycle_count = cycle_count + 1;
        rst_n = reset_value;
        done_event = events[N_CH-1:0];
        config_error_event = events[IRQ_W-1:N_CH];
        irq_eoi = eoi_mask;
        irq_enable = enable_mask;
        // Check outputs before rising edge
        #5;
        if (initialized)
            check_outputs("Before rising edge");
        // Rising clock edge
        clk = 1;
        // Reference model
        for (int i = 0; i < IRQ_W; i++) begin
            if (!reset_value)
                expected_status[i] = 0;
            else if (events[i])
                expected_status[i] = 1;
            else if (eoi_mask[i])
                expected_status[i] = 0;
        end
        // Wait for sequential logic to update
        #5;
        initialized = 1;
        check_outputs("After rising edge");
        // Falling clock edge
        clk = 0;
        #1;
        check_outputs("After falling edge");
    endtask

    initial begin
        // Initialize signals
        done = 0;
        clk = 0;
        rst_n = 1;
        done_event = '0;
        config_error_event = '0;
        irq_enable = '0;
        irq_eoi = '0;
        expected_status = '0;
        initialized = 0;
        cycle_count = 0;
        // Initial reset
        run_cycle(0, '0, '0, '0);
        // Directed testing
        $display("N_CH=%0d: Running directed tests", N_CH);
        alternate_mask = '0;
        for (int i = 0; i < IRQ_W; i++) begin
            alternate_mask[i] = (i % 2 == 0);
        end
        // Set all events while interrupts are disabled
        run_cycle(1, '1, '0, '0);
        // Enable all pending interrupts
        run_cycle(1, '0, '0, '1);
        // Disable all interrupts without clearing status
        run_cycle(1, '0, '0, '0);
        // Enable only selected interrupts
        run_cycle(1, '0, '0, alternate_mask);
        // Check sticky status
        repeat (5)
            run_cycle(1, '0, '0, '1);
        // Clear selected pending interrupts
        run_cycle(1, '0, alternate_mask, '1);
        // Clear remaining pending interrupts
        run_cycle(1, '0, ~alternate_mask, '1);
        // New events and EOI at the same time
        run_cycle(1, '1, '1, '1);
        // Check status retention
        run_cycle(1, '0, '0, '1);
        // Clear all interrupts
        run_cycle(1, '0, '1, '1);
        // Reset while events and EOI are active
        run_cycle(0, '1, '1, '1);
        // Exhaustive per-bit testing
        $display("N_CH=%0d: Running exhaustive tests", N_CH);

        for (int i = 0; i < IRQ_W; i++) begin
            single_bit = '0;
            single_bit[i] = 1'b1;
            for (int combination = 0;
                 combination < 32;
                 combination++) begin
                // Prepare the previous status
                run_cycle(
                    1,
                    combination[0] ? single_bit : '0,
                    '1,
                    '0
                );
                // Test every combination of:
                // Previous status, Event, EOI, Enable, Reset
                run_cycle(
                    combination[4],
                    combination[1] ? single_bit : '0,
                    combination[2] ? single_bit : '0,
                    combination[3] ? single_bit : '0
                );

            end
        end
        // Randomized multi-channel testing
        $display("N_CH=%0d: Running randomized tests", N_CH);

        for (int test_id = 0;
             test_id < RANDOM_TESTS;
             test_id++) begin
            for (int i = 0; i < IRQ_W; i++) begin
                random_events[i] = ($urandom_range(1, 0) == 1);
                random_eoi[i] = ($urandom_range(1, 0) == 1);
                random_enable[i] = ($urandom_range(1, 0) == 1);
            end

            run_cycle(
                ($urandom_range(31, 0) != 0),
                random_events,
                random_eoi,
                random_enable
            );

        end
        // Final reset
        run_cycle(0, '0, '0, '1);
        $display(
            "PASS: N_CH=%0d, IRQ_W=%0d, Exhaustive=%0d, Random=%0d, Cycles=%0d",
            N_CH, IRQ_W, IRQ_W * 32,
            RANDOM_TESTS, cycle_count
        );
        done = 1;
    end
endmodule


module tb_pwm_interrupt_controller;
    wire [7:0] done;
    interrupt_controller_test #(.N_CH(1))
        test_1 (.done(done[0]));
    interrupt_controller_test #(.N_CH(2))
        test_2 (.done(done[1]));
    interrupt_controller_test #(.N_CH(3))
        test_3 (.done(done[2]));
    interrupt_controller_test #(.N_CH(4))
        test_4 (.done(done[3]));
    interrupt_controller_test #(.N_CH(6))
        test_6 (.done(done[4]));
    interrupt_controller_test #(.N_CH(8))
        test_8 (.done(done[5]));
    interrupt_controller_test #(.N_CH(16))
        test_16 (.done(done[6]));
    interrupt_controller_test #(.N_CH(32))
        test_32 (.done(done[7]));

    initial begin
        wait (&done);
        $display("----------------------------------------");
        $display("ALL INTERRUPT CONTROLLER TESTS PASSED");
        $display("----------------------------------------");
        $finish;

    end
    // Simulation timeout
    initial begin
        #1000000;
        $fatal(1, "FAIL: Simulation timeout");
    end

endmodule
