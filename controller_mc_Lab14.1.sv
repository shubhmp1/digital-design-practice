module controller_mc
    import typedefs::*;
(
    input  logic        clk_i,
    input  logic        rst_n_i,
    input  logic [6:0]  opcode_i,
    input  logic [2:0]  funct3_i,
    input  logic [6:0]  funct7_i,
    output logic        pc_ctrl_o,
    output logic        pc_jump_ctrl_o,
    output logic        pc_en_ctrl_o,
    output logic [2:0]  imm_ctrl_o,
    output logic        data2_alu_ctrl_o,
    output alu_op_t     alu_ctrl_o,
    output logic [1:0]  data_mux_ctrl_o,
    output logic        rf_wen_ctrl_o,
    input  logic        alu_zero_i,
    input  logic        alu_less_i,
    output logic        dmem_we_ctrl_o,
    output logic        fetch_en_ctrl_o
);
    timeunit 1ns; timeprecision 100ps;

    logic cond;
    always_comb begin
    cond = 0;
    case (funct3_i)
        3'b000:cond = alu_zero_i;
        3'b001:cond = ~alu_zero_i;
        3'b100:cond = alu_less_i;
        3'b101:cond = ~alu_less_i;
        default: cond = 0;
    endcase
end

    alu_op_t alu_op;
    always_comb begin
    alu_op = ALU_ADD;
    case (funct3_i)
        3'b000: begin 
            if (~opcode_i[5]) begin
                alu_op = ALU_ADD;
            end else begin
                if (~funct7_i[5]) alu_op = ALU_ADD;
                else alu_op = ALU_SUB;
            end
        end
        3'b001: alu_op = ALU_SLL;
        3'b010: alu_op = ALU_SLT;
        3'b100: alu_op = ALU_XOR;
        3'b101: begin
            if (~funct7_i[5]) alu_op = ALU_SRL;
            else alu_op = ALU_SRA;
        end
        3'b110: alu_op = ALU_OR;
        3'b111: alu_op = ALU_AND;
        
        default: alu_op = ALU_ADD;
    endcase
    end

    always_comb begin
    imm_ctrl_o = 3'b000;
    case (opcode_i)
    OPCODE_LOAD: imm_ctrl_o = 3'b000;
    OPCODE_STORE: imm_ctrl_o = 3'b001;
    OPCODE_R_TYPE: imm_ctrl_o = 3'b000;
    OPCODE_I_TYPE_ALU: imm_ctrl_o = 3'b000;
    OPCODE_JALR: imm_ctrl_o = 3'b000;
    OPCODE_JAL: imm_ctrl_o = 3'b100;
    OPCODE_BRANCH: imm_ctrl_o = 3'b010;
    default: imm_ctrl_o = 3'b000;
    endcase
    end
    
    typedef enum logic [3:0] {FETCH, DECODE, MEMADDR, MEMREAD, MEMWRITE, REGWRITE, EXECUTER, EXECUTEI, JALR, JWRITE, JAL, BEQ, ALUWRITE} state_t;
    state_t current_state, next_state;

    always_ff @(posedge clk_i or negedge rst_n_i)begin
    if (!rst_n_i) begin
        current_state <= FETCH;
    end
    else begin
        current_state <= next_state;
    end
    end

    always_comb begin
    next_state = FETCH;
    case (current_state)
        REGWRITE, MEMWRITE, ALUWRITE, BEQ, JWRITE: next_state = FETCH;
        FETCH:  next_state = DECODE;
        DECODE: begin
                    case(opcode_i)
                        OPCODE_LOAD, OPCODE_STORE: next_state = MEMADDR;
                        OPCODE_R_TYPE: next_state = EXECUTER;
                        OPCODE_I_TYPE_ALU: next_state = EXECUTEI;
                        OPCODE_BRANCH: next_state = BEQ;
                        OPCODE_JAL: next_state = JAL;
                        OPCODE_JALR: next_state = JALR;
                        default: next_state = FETCH;
                    endcase
                end
        MEMADDR: if (opcode_i == OPCODE_LOAD) next_state = MEMREAD;
                 else next_state = MEMWRITE;
        MEMREAD: next_state = REGWRITE;
        EXECUTER, EXECUTEI: next_state = ALUWRITE;
        JAL, JALR: next_state = JWRITE;
        
        default: next_state = FETCH;
    endcase
    end

    always_comb begin
            pc_ctrl_o        = 1'b0;
            pc_jump_ctrl_o   = 1'b0;
            pc_en_ctrl_o     = 1'b0;
            data2_alu_ctrl_o = 1'b0;
            alu_ctrl_o       = ALU_ADD;
            data_mux_ctrl_o  = 2'b00;
            rf_wen_ctrl_o    = 1'b0;
            dmem_we_ctrl_o   = 1'b0;
            fetch_en_ctrl_o  = 1'b0;
        case(current_state)

            FETCH: fetch_en_ctrl_o = 1;
            DECODE: pc_en_ctrl_o = 1;
            MEMADDR: begin
                    data2_alu_ctrl_o = 0;
                    alu_ctrl_o = ALU_ADD;
                    end
            MEMREAD: dmem_we_ctrl_o = 0;
            MEMWRITE: dmem_we_ctrl_o = 1;
            REGWRITE: begin
                        data_mux_ctrl_o = 1;
                        rf_wen_ctrl_o = 1;
                        end
            EXECUTER:  
                        begin
                        data2_alu_ctrl_o = 1;
                        alu_ctrl_o = alu_op;
                        end
            EXECUTEI: alu_ctrl_o = alu_op;
            ALUWRITE: rf_wen_ctrl_o = 1;
            BEQ: begin
                pc_ctrl_o = cond;
                pc_en_ctrl_o = cond;
                data2_alu_ctrl_o = 1;
                alu_ctrl_o = ALU_SUB;
                end
            JAL: begin
            pc_ctrl_o = 1;
            pc_en_ctrl_o = 1;
            end
            JALR: begin
            pc_ctrl_o = 1;
            pc_jump_ctrl_o = 1;
            pc_en_ctrl_o = 1;
            end
            JWRITE: begin
            data_mux_ctrl_o = 2;
            rf_wen_ctrl_o = 1;
            end
        endcase
    end
    
endmodule : controller_mc