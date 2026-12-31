
module johnson_ring_counter #(
     parameter int WIDTH = 4
)(
    input logic clk,
    input logic rst_n,
    
    output logic [WIDTH-1:0]count 
    
);

    timeunit 1ns; timeprecision 100ps;

    always_ff @(posedge clk or negedge rst_n)begin
    if(!rst_n)
    count <= 0;
    else
    count <= {~count[0],count[WIDTH-1:1]};
    
    end
    

endmodule