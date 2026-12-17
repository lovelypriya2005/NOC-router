
`timescale 1ns/1ps

module tb_noc_router;

    // Clock and reset
    logic clk;
    logic rst_n;

    // Router inputs
    logic [159:0] in_data;
    logic [4:0] in_valid;
    logic [4:0] in_ready;

    // Router outputs
    logic [159:0] out_data;
    logic [4:0] out_valid;
    logic [4:0] out_ready;

    // Router coordinates
    logic [1:0] current_x;
    logic [1:0] current_y;

    // Test packet
    logic [31:0] test_packet;

    integer timeout_count;

    // Instantiate router
    noc_router #(
        .DATA_WIDTH(32),
        .FIFO_DEPTH(4)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),

        .in_data(in_data),
        .in_valid(in_valid),
        .in_ready(in_ready),

        .out_data(out_data),
        .out_valid(out_valid),
        .out_ready(out_ready),

        .current_x(current_x),
        .current_y(current_y)
    );

    // Clock generation: 10 ns period
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Main test
    initial begin

        $display("----------------------------------");
        $display("     NOC ROUTER TESTBENCH");
        $display("----------------------------------");

        // Initialize signals
        rst_n = 0;
        in_data = 160'b0;
        in_valid = 5'b00000;
        out_ready = 5'b00000;

        current_x = 2'd0;
        current_y = 2'd0;

        test_packet = {
            2'd1,       // Destination X = 1
            2'd0,       // Destination Y = 0
            4'd0,       // Source ID
            24'hABCDEF  // Payload
        };

        // Apply reset
        repeat (3) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        $display("RESET COMPLETE");

        // ----------------------------------
        // TEST 1: LOCAL INPUT TO EAST OUTPUT
        // ----------------------------------

        $display("");
        $display("TEST 1: LOCAL -> EAST");

        // Put packet on LOCAL input (port 0)
        in_data[31:0] = test_packet;
        in_valid[0] = 1'b1;

        // Wait until router accepts packet
        timeout_count = 0;

        while (!in_ready[0] && timeout_count < 20) begin
            @(negedge clk);
            timeout_count = timeout_count + 1;
        end

        if (!in_ready[0]) begin
            $display("FAIL: LOCAL input was not ready");
            $finish;
        end

        @(posedge clk);
        #1;

        in_valid[0] = 1'b0;

        $display("Packet accepted by LOCAL FIFO");

        // Wait for EAST output valid
        timeout_count = 0;

        while (!out_valid[3] && timeout_count < 20) begin
            @(negedge clk);
            timeout_count = timeout_count + 1;
        end

        if (!out_valid[3]) begin
            $display("FAIL: EAST output did not become valid");
            $finish;
        end

        // Check packet data
        if (out_data[127:96] !== test_packet) begin
            $display("FAIL: Packet data mismatch");
            $display("Expected: %h", test_packet);
            $display("Received: %h", out_data[127:96]);
            $finish;
        end

        $display("PASS: Packet reached EAST output");
        $display("Packet data: %h", out_data[127:96]);

        // Keep EAST stalled and verify packet remains stable
        repeat (2) begin
            @(negedge clk);

            if (!out_valid[3] ||
                out_data[127:96] !== test_packet) begin

                $display("FAIL: Packet changed while EAST was stalled");
                $finish;
            end
        end

        $display("PASS: Packet remained stable during stall");

        // Allow EAST output to accept packet
        out_ready[3] = 1'b1;

        @(posedge clk);
        #1;

        out_ready[3] = 1'b0;

        // Verify packet has been consumed
        @(negedge clk);

        if (out_valid[3]) begin
            $display("FAIL: EAST output still valid after transfer");
            $finish;
        end

        $display("PASS: Packet transfer completed");

        // ----------------------------------
        // TEST COMPLETE
        // ----------------------------------

        $display("");
        $display("----------------------------------");
        $display("ALL TEST 1 CHECKS PASSED");
        $display("----------------------------------");

        #20;
        $finish;

    end

endmodule
