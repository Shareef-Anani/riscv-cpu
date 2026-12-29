module imem #(parameter int WORDS = 2048)(
    input logic [31:0] addr,
    output logic [31:0] rdata
);

    logic [31:00] mem [0:WORDS-1];
    assign rdata = mem[addr[$clog2(WORDS)+1:2]];

endmodule
