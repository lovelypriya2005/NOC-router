
`timescale 1ns/1ps

module tb_routing_unit;

    logic [1:0] current_x, current_y;
    logic [1:0] dest_x, dest_y;
    logic [2:0] route;

    localparam logic [2:0] LOCAL = 3'b000;
    localparam logic [2:0] NORTH = 3'b001;
    localparam logic [2:0] SOUTH = 3'b010;
    localparam logic [2:0] EAST  = 3'b011;
    localparam logic [2:0] WEST  = 3'b100;

    integer passed = 0;
    integer failed = 0;

    routing_unit dut (
        .current_x(current_x),
        .current_y(current_y),
        .dest_x(dest_x),
        .dest_y(dest_y),
        .route(route)
    );

    task automatic check_route(
        input logic [1:0] cx,
        input logic [1:0] cy,
        input logic [1:0] dx,
        input logic [1:0] dy,
        input logic [2:0] expected
    );
        begin
            current_x = cx;
            current_y = cy;
            dest_x = dx;
            dest_y = dy;

            #10;

            if (route === expected) begin
                $display("PASS: current=(%0d,%0d), dest=(%0d,%0d), route=%b",
                         cx, cy, dx, dy, route);
                passed = passed + 1;
            end
            else begin
                $display("FAIL: current=(%0d,%0d), dest=(%0d,%0d), expected=%b, actual=%b",
                         cx, cy, dx, dy, expected, route);
                failed = failed + 1;
            end
        end
    endtask

    initial begin
        $display("Starting routing unit tests...");

        check_route(2'd0, 2'd0, 2'd0, 2'd0, LOCAL);
        check_route(2'd0, 2'd1, 2'd0, 2'd0, NORTH);
        check_route(2'd0, 2'd0, 2'd0, 2'd1, SOUTH);
        check_route(2'd0, 2'd0, 2'd1, 2'd0, EAST);
        check_route(2'd1, 2'd0, 2'd0, 2'd0, WEST);

        $display("--------------------------------");
        $display("Total tests: %0d", passed + failed);
        $display("Passed:      %0d", passed);
        $display("Failed:      %0d", failed);
        $display("--------------------------------");

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        $finish;
    end

endmodule
