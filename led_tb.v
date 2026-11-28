`timescale 1ns/1ps

module led_tb();
    reg clk;
    reg rst;
    wire data;

    LED_CTRL t1(.clk(clk),
                .rst(rst),
                .data(data));

    initial begin
        clk = 0;
        rst = 1;
        #20
        rst = 0;
        #125000000
        $finish();
    end

    always #4 clk = ~clk;

    




endmodule