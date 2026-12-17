module router_arbiter (
    input  logic clk,
    input  logic rst_n,
    input  logic [3:0] request,
    output logic [3:0] grant
);

    logic [1:0] last_grant;
    logic [1:0] selected;
    logic found;

    integer i;
    integer idx;

    // Combinational arbitration logic
    always_comb begin
        grant    = 4'b0000;
        selected = last_grant;
        found    = 1'b0;

        // Search starting after the last granted input
        for (i = 1; i <= 4; i = i + 1) begin
            idx = (last_grant + i) % 4;

            if (!found && request[idx]) begin
                grant[idx] = 1'b1;
                selected   = idx;
                found      = 1'b1;
            end
        end
    end

    // Remember the granted input
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            last_grant <= 2'd3;
        end
        else if (|grant) begin
            last_grant <= selected;
        end
    end

endmodule
