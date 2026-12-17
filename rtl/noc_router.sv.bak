
module noc_router #(
    parameter DATA_WIDTH = 32,
    parameter FIFO_DEPTH = 4
) (
    input  logic clk,
    input  logic rst_n,

    // Input order: LOCAL, NORTH, SOUTH, EAST, WEST
    input  logic [5*DATA_WIDTH-1:0] in_data,
    input  logic [4:0] in_valid,
    output logic [4:0] in_ready,

    // Output order: LOCAL, NORTH, SOUTH, EAST, WEST
    output logic [5*DATA_WIDTH-1:0] out_data,
    output logic [4:0] out_valid,
    input  logic [4:0] out_ready,

    // Current router coordinates
    input  logic [1:0] current_x,
    input  logic [1:0] current_y
);

    // =================================================
    // 1. INTERNAL SIGNAL DECLARATIONS
    // =================================================

    logic [5*DATA_WIDTH-1:0] fifo_data;

    logic [4:0] fifo_full;
    logic [4:0] fifo_empty;
    logic [4:0] fifo_wr_en;
    logic [4:0] fifo_rd_en;

    logic [$clog2(FIFO_DEPTH+1)-1:0] fifo_count [0:4];

    // Routing decision for each input
    logic [14:0] route_select;

    // Request and grant matrices
    logic [4:0] request_matrix [0:4];
    logic [4:0] grant_matrix [0:4];

    // Crossbar selector
    logic [14:0] crossbar_select;


    // =================================================
    // 2. INPUT READY AND FIFO WRITE CONTROL
    // =================================================

    always_comb begin
        in_ready  = 5'b00000;
        fifo_wr_en = 5'b00000;

        for (integer handshake_i = 0;
             handshake_i < 5;
             handshake_i = handshake_i + 1) begin

            in_ready[handshake_i] =
                !fifo_full[handshake_i];

            fifo_wr_en[handshake_i] =
                in_valid[handshake_i] &&
                in_ready[handshake_i];

        end
    end


    // =================================================
    // 3. FIVE INPUT FIFOS
    // =================================================

    genvar p;

    generate
        for (p = 0; p < 5; p = p + 1) begin : INPUT_FIFOS

            input_fifo #(
                .DATA_WIDTH(DATA_WIDTH),
                .DEPTH(FIFO_DEPTH)
            ) fifo_inst (

                .clk      (clk),
                .rst_n    (rst_n),

                .wr_en    (fifo_wr_en[p]),
                .rd_en    (fifo_rd_en[p]),

                .data_in  (
                    in_data[p*DATA_WIDTH +: DATA_WIDTH]
                ),

                .data_out (
                    fifo_data[p*DATA_WIDTH +: DATA_WIDTH]
                ),

                .full     (fifo_full[p]),
                .empty    (fifo_empty[p]),
                .count    (fifo_count[p])

            );

        end
    endgenerate


    // =================================================
    // 4. FIVE ROUTING UNITS
    // =================================================
    //
    // Packet format:
    // [31:30] Destination X
    // [29:28] Destination Y
    // [27:24] Source ID
    // [23:0]  Payload
    //
    // =================================================

    generate
        for (p = 0; p < 5; p = p + 1) begin : ROUTING_UNITS

            routing_unit route_inst (

                .current_x(current_x),
                .current_y(current_y),

                .dest_x(
                    fifo_data[p*DATA_WIDTH+30 +: 2]
                ),

                .dest_y(
                    fifo_data[p*DATA_WIDTH+28 +: 2]
                ),

                .route(
                    route_select[p*3 +: 3]
                )

            );

        end
    endgenerate


    // =================================================
    // 5. REQUEST MATRIX GENERATION
    // =================================================

    always_comb begin

        for (integer req_o = 0;
             req_o < 5;
             req_o = req_o + 1) begin

            request_matrix[req_o] = 5'b00000;

            for (integer req_k = 0;
                 req_k < 5;
                 req_k = req_k + 1) begin

                if (!fifo_empty[req_k] &&
                    (route_select[req_k*3 +: 3] == req_o)) begin

                    request_matrix[req_o][req_k] = 1'b1;

                end
            end
        end
    end


    // =================================================
    // 6. FIVE OUTPUT ARBITERS
    // =================================================

    generate
        for (p = 0; p < 5; p = p + 1) begin : OUTPUT_ARBITERS

            noc_arbiter5 arbiter_inst (

                .clk     (clk),
                .rst_n   (rst_n),

                .request (request_matrix[p]),
                .grant   (grant_matrix[p]),

                .advance (
                    (|grant_matrix[p]) && out_ready[p]
                )

            );

        end
    endgenerate


    // =================================================
    // 7. CROSSBAR SELECTION AND OUTPUT VALID
    // =================================================

    always_comb begin

        crossbar_select = {5{3'b111}};
        out_valid = 5'b00000;

        for (integer select_o = 0;
             select_o < 5;
             select_o = select_o + 1) begin

            out_valid[select_o] =
                |grant_matrix[select_o];

            for (integer select_k = 0;
                 select_k < 5;
                 select_k = select_k + 1) begin

                if (grant_matrix[select_o][select_k]) begin

                    crossbar_select[select_o*3 +: 3] =
                        select_k;

                end
            end
        end
    end


    // =================================================
    // 8. CROSSBAR
    // =================================================

    crossbar #(
        .DATA_WIDTH(DATA_WIDTH),
        .NUM_PORTS(5)
    ) crossbar_inst (

        .data_in  (fifo_data),
        .select   (crossbar_select),
        .data_out (out_data)

    );


    // =================================================
    // 9. FIFO READ CONTROL
    // =================================================
    //
    // A packet is removed only when:
    // 1. An input has been granted.
    // 2. The corresponding output is ready.
    //
    // =================================================

    always_comb begin

        fifo_rd_en = 5'b00000;

        for (integer read_o = 0;
             read_o < 5;
             read_o = read_o + 1) begin

            if (out_ready[read_o] &&
                out_valid[read_o]) begin

                for (integer read_k = 0;
                     read_k < 5;
                     read_k = read_k + 1) begin

                    if (grant_matrix[read_o][read_k]) begin

                        fifo_rd_en[read_k] = 1'b1;

                    end
                end
            end
        end
    end

endmodule



// =====================================================
// FIVE-REQUESTER ROUND-ROBIN ARBITER
// =====================================================

module noc_arbiter5 (

    input  logic       clk,
    input  logic       rst_n,

    input  logic [4:0] request,
    input  logic       advance,

    output logic [4:0] grant

);

    integer arb_i;
    integer seq_i;
    integer idx;

    logic [2:0] last_grant;
    logic [2:0] selected;

    logic found;

    // Stall locking
    logic locked;
    logic [4:0] held_grant;


    // =================================================
    // 1. ROUND-ROBIN GRANT SELECTION
    // =================================================

    always_comb begin

        grant = 5'b00000;
        selected = last_grant;
        found = 1'b0;
        idx = 0;

        if (locked) begin

            grant = held_grant;

        end
        else begin

            for (arb_i = 1;
                 arb_i <= 5;
                 arb_i = arb_i + 1) begin

                idx = (last_grant + arb_i) % 5;

                if (!found && request[idx]) begin

                    grant[idx] = 1'b1;
                    selected = idx;
                    found = 1'b1;

                end
            end
        end
    end


    // =================================================
    // 2. ARBITER STATE UPDATE
    // =================================================

    always_ff @(posedge clk) begin

        if (!rst_n) begin

            last_grant <= 3'd4;
            locked <= 1'b0;
            held_grant <= 5'b00000;

        end
        else begin

            if (locked) begin

                if (advance) begin

                    for (seq_i = 0;
                         seq_i < 5;
                         seq_i = seq_i + 1) begin

                        if (held_grant[seq_i]) begin
                            last_grant <= seq_i;
                        end

                    end

                    locked <= 1'b0;
                    held_grant <= 5'b00000;

                end
            end

            else if (|grant) begin

                if (advance) begin

                    last_grant <= selected;

                end
                else begin

                    locked <= 1'b1;
                    held_grant <= grant;

                end
            end
        end
    end

endmodule
