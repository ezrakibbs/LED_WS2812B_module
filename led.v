// WS2812B LED module
// excepts 24 bit data; 8 bits green, 8 bits red, 8 bits blue
// Order
//  - G7, G6, G5...... R7, R6, R5...... B2, B1, B0
//  - G7 is sent first and then B0 is sent last


module LED_CTRL(
    // input wire [23:0] top,
    // input wire [23:0] bottom,
    // input wire [23:0] left,
    // input wire [23:0] right,
    input clk,
    input rst,
    output reg data
    );

    // assumming 125MHz clock => 8ns clock period
    localparam integer t0H = 50;    // 0.4us / 8ns
    localparam integer t0L = 106;   // 0.85us / 8ns
    localparam integer t1H = 106;
    localparam integer t1L = 50;
    localparam integer tReset = 7500;   // 60us / 8ns (minimum 50us)
    localparam integer one_sec = 125000000;

    //

    wire [23:0] blue_val;
    wire [23:0] off_val;
    assign blue_val = 24'b0000_0000_0000_0000_0000_1111;
    assign off_val = 24'b0000_0000_0000_0000_0000_0000;
    

    reg state1;
    reg state2;
    reg [4:0] shift_count;
    reg [12:0] time_count;
    reg [27:0] second_count;
    reg [1:0] third_count;
    reg done_flag;
    always@(posedge clk) begin
        if(rst) begin
            data <= 0;
            state1 <= 0;
            state2 <= 0;
            shift_count <= 23;
            time_count <= 0;
            done_flag <= 0;
        end
        else begin
            if(third_count == 3) begin
                state1 <= ~state1;
                data <= 0;
                shift_count <= 23;
                time_count <= 0;
                done_flag <= 0;
            end

            else begin
                if(done_flag == 1) begin
                    data <= 0;
                    time_count <= time_count + 1;
                    if(time_count == tReset) begin 
                        shift_count <= 23;
                        done_flag <= 0;
                        time_count <= 0;
                    end
                end
                else begin
                    if(state1 == 0) begin
                        if(blue_val[shift_count] == 0) begin
                            if(state2 == 0) begin
                                data <= 1;
                                time_count <= time_count + 1;
                                if(time_count == t0H) begin
                                    time_count <= 0;
                                    state2 <= 1;
                                end
                            end
                            if(state2 == 1) begin
                                data <= 0;
                                time_count <= time_count + 1;
                                if(time_count == t0L) begin
                                    time_count <= 0;
                                    state2 <= 0;
                                    if(shift_count > 0) begin
                                        shift_count <= shift_count - 1;
                                    end
                                    else begin
                                        shift_count <= 0;
                                        done_flag <= 1;
                                    end
                                end
                            end
                        end

                        if(blue_val[shift_count] == 1) begin
                            if(state2 == 0) begin
                                data <= 1;
                                time_count <= time_count + 1;
                                if(time_count == t1H) begin
                                    time_count <= 0;
                                    state2 <= 1;
                                end
                            end
                            if(state2 == 1) begin
                                data <= 0;
                                time_count <= time_count + 1;
                                if(time_count == t1L) begin
                                    time_count <= 0;
                                    state2 <= 0;
                                    if(shift_count > 0) begin
                                        shift_count <= shift_count - 1;
                                    end
                                    else begin
                                        shift_count <= 0;
                                        done_flag <= 1;
                                    end
                                end
                            end
                        end
                    end
                    if(state1 == 1) begin
                        if(off_val[shift_count] == 0) begin
                            if(state2 == 0) begin
                                data <= 1;
                                time_count <= time_count + 1;
                                if(time_count == t0H) begin
                                    time_count <= 0;
                                    state2 <= 1;
                                end
                            end
                            if(state2 == 1) begin
                                data <= 0;
                                time_count <= time_count + 1;
                                if(time_count == t0L) begin
                                    time_count <= 0;
                                    state2 <= 0;
                                    if(shift_count > 0) begin
                                        shift_count <= shift_count - 1;
                                    end
                                    else begin
                                        shift_count <= 0;
                                        done_flag <= 1;
                                    end
                                end
                            end
                        end

                        if(off_val[shift_count] == 1) begin
                            if(state2 == 0) begin
                                data <= 1;
                                time_count <= time_count + 1;
                                if(time_count == t1H) begin
                                    time_count <= 0;
                                    state2 <= 1;
                                end
                            end
                            if(state2 == 1) begin
                                data <= 0;
                                time_count <= time_count + 1;
                                if(time_count == t1L) begin
                                    time_count <= 0;
                                    state2 <= 0;
                                    if(shift_count > 0) begin
                                        shift_count <= shift_count - 1;
                                    end
                                    else begin
                                        shift_count <= 0;
                                        done_flag <= 1;
                                    end
                                end
                            end
                        end

                    end
                end
            end
        end
    end


    
    always@(posedge clk) begin
        if(rst) begin
            second_count <= 0;
            third_count <= 0;
        end

        else begin
            second_count <= second_count + 1;
            if(second_count == one_sec) begin
                second_count <= 0;
                third_count <= third_count + 1;
            end
            if(third_count == 3) begin
                third_count <= 0;
            end
        end

    end
endmodule