
module crossbar #(
    parameter DATA_WIDTH = 32,
    parameter NUM_PORTS  = 5
) (
    input  logic [NUM_PORTS*DATA_WIDTH-1:0] data_in,
    input  logic [NUM_PORTS*3-1:0]          select,
    output logic [NUM_PORTS*DATA_WIDTH-1:0] data_out
);

    integer out_port;
    integer in_port;

    always_comb begin
        data_out = '0;

        for (out_port = 0;
             out_port < NUM_PORTS;
             out_port = out_port + 1) begin

            in_port = select[out_port*3 +: 3];

            if (in_port < NUM_PORTS) begin
                data_out[out_port*DATA_WIDTH +: DATA_WIDTH]
                    = data_in[in_port*DATA_WIDTH +: DATA_WIDTH];
            end
        end
    end

endmodule
