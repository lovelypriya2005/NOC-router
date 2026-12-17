module routing_unit (
    input  logic [1:0] current_x,
    input  logic [1:0] current_y,
    input  logic [1:0] dest_x,
    input  logic [1:0] dest_y,
    output logic [2:0] route
);

    localparam logic [2:0] LOCAL = 3'b000;
    localparam logic [2:0] NORTH = 3'b001;
    localparam logic [2:0] SOUTH = 3'b010;
    localparam logic [2:0] EAST  = 3'b011;
    localparam logic [2:0] WEST  = 3'b100;

    always_comb begin
        if (dest_x > current_x)
            route = EAST;
        else if (dest_x < current_x)
            route = WEST;
        else if (dest_y > current_y)
            route = NORTH;
        else if (dest_y < current_y)
            route = SOUTH;
        else
            route = LOCAL;
    end

endmodule
