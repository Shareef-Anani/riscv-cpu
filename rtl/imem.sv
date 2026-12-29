// FPGA-ready: synchronous read so Quartus can use M9K block RAM.
module imem #(parameter int WORDS = 2048, parameter INIT_FILE = "") (
  input  logic        clk,
  input  logic [31:0] addr_next,
  output logic [31:0] rdata
);
  logic [31:0] mem [0:WORDS-1];
  initial if (INIT_FILE != "") $readmemh(INIT_FILE, mem);
  always_ff @(posedge clk) rdata <= mem[addr_next[$clog2(WORDS)+1:2]];
endmodule
