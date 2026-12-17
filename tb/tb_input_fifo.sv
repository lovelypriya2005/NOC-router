
`timescale 1ns/1ps

module tb_input_fifo;

    parameter DATA_WIDTH = 32;
    parameter DEPTH = 4;

    logic clk;
    logic rst_n;
    logic wr_en;
    logic rd_en;
    logic [DATA_WIDTH-1:0] data_in;
    logic [DATA_WIDTH-1:0] data_out;
    logic full;
    logic empty;
    logic [$clog2(DEPTH+1)-1:0] count;

    // Instantiate the FIFO
    input_fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .data_in(data_in),
        .data_out(data_out),
        .full(full),
        .empty(empty),
        .count(count)
    );

    // Generate a 10 ns clock
    initial clk = 0;
    always #5 clk = ~clk;

    // Check expected FIFO status
    task check_status(
        input integer expected_count,
        input logic expected_full,
        input logic expected_empty
    );
    begin
        if (count !== expected_count ||
            full !== expected_full ||
            empty !== expected_empty) begin

            $display("FAIL: count=%0d full=%b empty=%b",
                     count, full, empty);
            $display("Expected: count=%0d full=%b empty=%b",
                     expected_count, expected_full, expected_empty);
            $fatal(1, "FIFO status mismatch");
        end
    end
    endtask

    // Write one item into the FIFO
    task write_item(input logic [DATA_WIDTH-1:0] value);
    begin
        @(negedge clk);
        wr_en = 1;
        rd_en = 0;
        data_in = value;

        @(posedge clk);
        #1;
        wr_en = 0;
    end
    endtask

    // Read one item and check its value
    task read_item(input logic [DATA_WIDTH-1:0] expected_value);
    begin
        @(negedge clk);
        wr_en = 0;
        rd_en = 1;

        // FIFO output is the oldest item before the read edge
        #1;
        if (data_out !== expected_value) begin
            $display("FAIL: data_out=%h expected=%h",
                     data_out, expected_value);
            $fatal(1, "FIFO data mismatch");
        end

        @(posedge clk);
        #1;
        rd_en = 0;
    end
    endtask

    initial begin
        rst_n = 0;
        wr_en = 0;
        rd_en = 0;
        data_in = '0;

        $display("Starting input_fifo verification...");

        // Reset
        repeat (2) @(posedge clk);
        #1;
        rst_n = 1;
        check_status(0, 0, 1);
        $display("PASS: Reset");

        // Test 1: Write one item
        write_item(32'hA1);
        check_status(1, 0, 0);
        $display("PASS: Single write");

        // Test 2: Read the item back
        read_item(32'hA1);
        check_status(0, 0, 1);
        $display("PASS: Single read");

        // Test 3: FIFO ordering
        write_item(32'h11);
        write_item(32'h22);
        write_item(32'h33);
        check_status(3, 0, 0);

        read_item(32'h11);
        read_item(32'h22);
        read_item(32'h33);
        check_status(0, 0, 1);
        $display("PASS: FIFO ordering");

        // Test 4: Fill the FIFO
        write_item(32'hA);
        write_item(32'hB);
        write_item(32'hC);
        write_item(32'hD);
        check_status(4, 1, 0);
        $display("PASS: Full condition");

        // Test 5: Attempt write while full
        write_item(32'hEE);
        check_status(4, 1, 0);
        $display("PASS: Write blocked when full");

        // Test 6: Drain FIFO and check order
        read_item(32'hA);
        read_item(32'hB);
        read_item(32'hC);
        read_item(32'hD);
        check_status(0, 0, 1);
        $display("PASS: Drain FIFO");

        // Test 7: Attempt read while empty
        @(negedge clk);
        rd_en = 1;
        wr_en = 0;
        @(posedge clk);
        #1;
        rd_en = 0;
        check_status(0, 0, 1);
        $display("PASS: Read blocked when empty");

        // Test 8: Simultaneous read and write
        write_item(32'h55);
        write_item(32'h66);

        @(negedge clk);
        wr_en = 1;
        rd_en = 1;
        data_in = 32'h77;

        // Oldest item must be visible before the edge
        #1;
        if (data_out !== 32'h55)
            $fatal(1, "FAIL: Simultaneous read/write data mismatch");

        @(posedge clk);
        #1;
        wr_en = 0;
        rd_en = 0;

        check_status(2, 0, 0);
        read_item(32'h66);
        read_item(32'h77);
        check_status(0, 0, 1);
        $display("PASS: Simultaneous read/write");

        $display("----------------------------------");
        $display("ALL FIFO TESTS PASSED");
        $display("----------------------------------");
        $finish;
    end

endmodule
