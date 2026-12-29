// FPGA-ready data memory: byte-enable RAM on the falling clock edge, so it maps to M9K block RAM.
module dmem #(parameter int WORDS = 2048) (
  input  logic        clk,
  input  logic        we,
  input  logic [3:0]  be,
  input  logic [31:0] addr,
  input  logic [31:0] wdata,
  output logic [31:0] rdata
);
  logic [3:0][7:0] mem [0:WORDS-1];
  logic [$clog2(WORDS)-1:0] idx;
  assign idx = addr[$clog2(WORDS)+1:2];

  always_ff @(negedge clk) begin
    if (we) begin
      if (be[0]) mem[idx][0] <= wdata[7:0];
      if (be[1]) mem[idx][1] <= wdata[15:8];
      if (be[2]) mem[idx][2] <= wdata[23:16];
      if (be[3]) mem[idx][3] <= wdata[31:24];
    end
    rdata <= mem[idx];
  end
endmodule
