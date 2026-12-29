module dmem #(parameter int WORDS = 2048) (
  input  logic clk,
  input  logic we,
  input  logic [3:0] be,
  input  logic [31:0] addr,
  input  logic [31:0] wdata,
  output logic [31:0] rdata
);
  logic [31:0] mem [0:WORDS-1];
  logic [$clog2(WORDS)-1:0] idx;
  
  assign idx   = addr[$clog2(WORDS)+1:2];
  assign rdata = mem[idx];
  
  always_ff @(posedge clk)
    if (we)
        for (int i = 0; i < 4; i++)
            if (be[i])
                mem[idx][8*i +: 8] <= wdata[8*i +: 8];

endmodule
