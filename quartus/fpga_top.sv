// DE2-115 wrapper: 50 MHz clock, KEY[0] as reset (pressed = 0), LED register on the 18 red LEDs.
module fpga_top (
  input  logic CLOCK_50,
  input  logic [3:0] KEY,
  output logic [17:0] LEDR
);
  logic [31:0] leds;

  cpu #(.IMEM_INIT("blink.hex")) u_cpu (
    .clk (CLOCK_50),
    .rst (~KEY[0]),
    .leds (leds)
  );

  assign LEDR = leds[17:0];
endmodule