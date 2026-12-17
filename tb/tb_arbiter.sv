
`timescale 1ns/1ps

module tb_router_arbiter;

    logic clk;
    logic rst_n;
    logic [3:0] request;
    logic [3:0] grant;

    // Instantiate the arbiter
    router_arbiter dut (
        .clk(clk),
        .rst_n(rst_n),
        .request(request),
        .grant(grant)
    );

    // 10 ns clock
    initial clk = 0;
    always #5 clk = ~clk;

    // Check that the expected input receives the grant
    task check_grant(
        input logic [3:0] expected_grant
    );
    begin
        #1;
        if (grant !== expected_grant) begin
            $display("FAIL: request=%b grant=%b expected=%b",
                     request, grant, expected_grant);
            $fatal(1, "Arbiter grant mismatch");
        end
    end
    endtask

    initial begin
        rst_n = 0;
        request = 4'b0000;

        $display("Starting arbiter verification...");

        // Reset arbiter
        repeat (2) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        // Test 1: No requests
        request = 4'b0000;
        check_grant(4'b0000);
        $display("PASS: No requests");

        // Test 2: Only input 2 requests
        request = 4'b0100;
        check_grant(4'b0100);
        @(posedge clk);
        #1;
        $display("PASS: Single request");

        // Test 3: All inputs request simultaneously.
        // Previous winner was input 2, so input 3 wins next.
        @(negedge clk);
        request = 4'b1111;
        check_grant(4'b1000);
        @(posedge clk);
        #1;

        // After input 3 wins, priority wraps to input 0.
        check_grant(4'b0001);
        $display("PASS: Round-robin rotation");

        @(posedge clk);
        #1;

        // Then input 1 wins.
        check_grant(4'b0010);
        @(posedge clk);
        #1;

        // Then input 2 wins.
        check_grant(4'b0100);
        $display("PASS: Full rotation");

        // Test 4: Only input 1 requests.
        @(negedge clk);
        request = 4'b0010;
        check_grant(4'b0010);
        $display("PASS: Single active requester");

        // Test 5: No requests again
        @(negedge clk);
        request = 4'b0000;
        check_grant(4'b0000);
        $display("PASS: Idle condition");

        $display("----------------------------------");
        $display("ALL ARBITER TESTS PASSED");
        $display("----------------------------------");

        $finish;
    end

endmodule
