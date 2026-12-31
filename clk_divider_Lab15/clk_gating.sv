module clk_gating (
    input logic clk,
    input logic en,
    
    output logic out
    
    
);

    logic en_latch;

    always_latch begin
    if (!clk)
    en_latch <= en;
    end
        
    assign out = en_latch & clk;

endmodule