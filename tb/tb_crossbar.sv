
`timescale 1ns/1ps

module tb_crossbar;

    parameter DATA_WIDTH = 32;
    parameter NUM_PORTS  = 5;

    logic [NUM_PORTS*DATA_WIDTH-1:0] data_in;
    logic [NUM_PORTS*3-1:0] select;
    logic [NUM_PORTS*DATA_WIDTH-1:0] data_out;

    // Instantiate crossbar
    crossbar #(
        .DATA_WIDTH(DATA_WIDTH),
        .NUM_PORTS(NUM_PORTS)
    ) dut (
        .data_in(data_in),
        .select(select),
        .data_out(data_out)
    );

    initial begin
        $display("Starting crossbar verification...");

        // Assign a unique data pattern to each input
        data_in[31:0]    = 32'hAAAA0000; // LOCAL
        data_in[63:32]   = 32'hBBBB0001; // NORTH
        data_in[95:64]   = 32'hCCCC0002; // SOUTH
        data_in[127:96]  = 32'hDDDD0003; // EAST
        data_in[159:128] = 32'hEEEE0004; // WEST

        // Test 1: Each output selects its matching input
        select[2:0]   = 3'd0;
        select[5:3]   = 3'd1;
        select[8:6]   = 3'd2;
        select[11:9]  = 3'd3;
        select[14:12] = 3'd4;

        #1;

        if (data_out[31:0] !== 32'hAAAA0000 ||
            data_out[63:32] !== 32'hBBBB0001 ||
            data_out[95:64] !== 32'hCCCC0002 ||
            data_out[127:96] !== 32'hDDDD0003 ||
            data_out[159:128] !== 32'hEEEE0004)
            $fatal(1, "FAIL: Straight-through routing");

        $display("PASS: Straight-through routing");

        // Test 2: Change output connections
        // Output 0 selects input 3
        // Output 1 selects input 4
        // Output 2 selects input 0
        // Output 3 selects input 2
        // Output 4 selects input 1
        select[2:0]   = 3'd3;
        select[5:3]   = 3'd4;
        select[8:6]   = 3'd0;
        select[11:9]  = 3'd2;
        select[14:12] = 3'd1;

        #1;

        if (data_out[31:0] !== 32'hDDDD0003 ||
            data_out[63:32] !== 32'hEEEE0004 ||
            data_out[95:64] !== 32'hAAAA0000 ||
            data_out[127:96] !== 32'hCCCC0002 ||
            data_out[159:128] !== 32'hBBBB0001)
            $fatal(1, "FAIL: Crossbar switching");

        $display("PASS: Crossbar switching");

        // Test 3: Invalid selector should produce zero
        select[2:0] = 3'd7;

        #1;

        if (data_out[31:0] !== 32'b0)
            $fatal(1, "FAIL: Invalid selector handling");

        $display("PASS: Invalid selector handling");

        $display("----------------------------------");
        $display("ALL CROSSBAR TESTS PASSED");
        $display("----------------------------------");

        $finish;
    end

endmodule
