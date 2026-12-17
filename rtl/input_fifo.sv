
module input_fifo #(
    parameter DATA_WIDTH = 32,
    parameter DEPTH      = 4
) (
    input  logic clk,
    input  logic rst_n,
    input  logic wr_en,
    input  logic rd_en,
    input  logic [DATA_WIDTH-1:0] data_in,

    output logic [DATA_WIDTH-1:0] data_out,
    output logic full,
    output logic empty,
    output logic [$clog2(DEPTH+1)-1:0] count
);

    localparam PTR_WIDTH = $clog2(DEPTH); //5

    logic [DATA_WIDTH-1:0] mem [0:DEPTH-1];
    logic [PTR_WIDTH-1:0] wr_ptr;
    logic [PTR_WIDTH-1:0] rd_ptr;

    logic do_write;
    logic do_read;

    assign full  = (count == DEPTH);
    assign empty = (count == 0);

    // Accept writes only when space is available.
    // Accept reads only when data is available.
    assign do_write = wr_en && !full;
    assign do_read  = rd_en && !empty;

    // Combinational front of the FIFO.
    // data_out is meaningful when empty = 0.
    always_comb begin
        if (!empty)
            data_out = mem[rd_ptr];
        else
            data_out = '0;
    end

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            wr_ptr <= '0;
            rd_ptr <= '0;
            count  <= '0;
        end else begin

            if (do_write) begin
                mem[wr_ptr] <= data_in;

                if (wr_ptr == DEPTH-1)
                    wr_ptr <= '0;
                else
                    wr_ptr <= wr_ptr + 1'b1;
            end

            if (do_read) begin
                if (rd_ptr == DEPTH-1)
                    rd_ptr <= '0;
                else
                    rd_ptr <= rd_ptr + 1'b1;
            end

            case ({do_write, do_read})
                2'b10: count <= count + 1'b1;
                2'b01: count <= count - 1'b1;
                default: count <= count;
            endcase
        end
    end

endmodule
