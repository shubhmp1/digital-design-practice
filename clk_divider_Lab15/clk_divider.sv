
module clk_divider #(
     parameter int WIDTH = 4
)(
    input logic clk,
    input logic rst_n,
    
    output logic clk_div

);

    logic [WIDTH-1:0] johnson_out;
    localparam logic [WIDTH-1:0] div_value = 1; // Phase offset
    logic en;
    
    johnson_ring_counter#(
    .WIDTH (WIDTH))
    u_johnson_ring_counter (
        .clk   (clk),
        .rst_n   (rst_n),
        .count (johnson_out)
    );

    assign en = (div_value == johnson_out);
        
    clk_gating u_clk_gating(
        .clk   (clk),
        .en   (en),
        .out (clk_div)
    );

endmodule
