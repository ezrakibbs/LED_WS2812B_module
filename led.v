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
    output reg test_clk,
    output reg data
    );

    // test clk code for measuring on o scope
    always@(posedge clk) begin
        if(rst)
            test_clk <= 0;
        else
            test_clk <= ~test_clk;
    end

    // assumming 125MHz clock => 8ns clock period
    localparam t0H = 40;        // 320ns / 8ns
    localparam t0L = 119;       // 952ns / 8ns
    localparam t1H = 119;       // 952ns / 8ns
    localparam t1L = 119;       // 952ns / 8ns
    localparam tReset = 65000;  // 520us / 8ns (minimum 280us)
    localparam one_sec = 125000000; // this is not a second it is 520us

    // states
    localparam IDLE_st = 0,
               TRANS_PHASE1_st = 1,
               TRANS_PHASE2_st = 2,
               EVAL_INDEX_st = 3,
               TRANS_RST_st = 4;

    // new transmission
    reg start_transmission;
    reg [26:0] second_count;
    reg flip_color;
    always@(posedge clk) begin
        if(rst) begin
            start_transmission <= 0;
            second_count <= 0;
            flip_color <= 0;
        end
        else begin
            if(state == IDLE_st) begin
                second_count <= second_count + 1;
                if((second_count == one_sec)) begin
                    start_transmission <= 1;
                    flip_color <= ~flip_color;
                end
            end
            else begin
                second_count <= 0;
                start_transmission <= 0;
            end
        end
    end



    wire [47:0] blu_val;
    wire [47:0] red_val;
    assign blu_val = 48'b0000_0000_0000_0000_1111_1111_1111_1111_1111_1111_1111_1111;
    assign red_val = 48'b0000_0000_1111_1111_0000_0000_0011_1111_0011_1111_0011_1111;
    // assign blu_val = 48'b0000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000;
    // assign red_val = 48'b0000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000;


    reg [5:0] index;
    reg [6:0] phase1_time_count;
    reg [6:0] phase2_time_count;
    reg [15:0] phase_rst_time_count;
    reg [2:0] state;
    reg [2:0] next_state;
    always@(posedge clk) begin
        if(rst || (state == IDLE_st)) begin
            index <= 47;
            phase1_time_count <= 0;
            phase2_time_count <= 0;
            phase_rst_time_count <= 0;
            data <= 0;
        end

        else begin
            if(state == TRANS_PHASE1_st) begin
                data <= 1;
                phase1_time_count <= phase1_time_count + 1;
            end
            else if(state == TRANS_PHASE2_st) begin
                data <= 0;
                phase2_time_count <= phase2_time_count + 1;
            end
            else if(state == EVAL_INDEX_st) begin
                data <= 0;
                phase1_time_count <= 0;
                phase2_time_count <= 0;
                phase_rst_time_count <= 0;
                if(index > 0) begin
                    index <= index - 1;
                end
            end
            else if(state == TRANS_RST_st) begin
                data <= 0;
                phase_rst_time_count <= phase_rst_time_count + 1;
            end
        end
    end



    // next state logic
    wire [6:0] high_time;
    wire [6:0] low_time;
    wire [6:0] high_time_color1;
    wire [6:0] low_time_color1;
    wire [6:0] high_time_color2;
    wire [6:0] low_time_color2;
    assign high_time_color1 = blu_val[index] ? t1H : t0H;
    assign low_time_color1 = blu_val[index] ? t1L : t0L;
    assign high_time_color2 = red_val[index] ? t1H : t0H;
    assign low_time_color2 = red_val[index] ? t1L : t0L;
    assign high_time = flip_color ? high_time_color1 : high_time_color2;
    assign low_time = flip_color ? low_time_color1: low_time_color2;
    always@(*) begin
        if(state == IDLE_st) begin
            if(start_transmission == 1) begin
                next_state = TRANS_PHASE1_st;
            end
            else begin
                next_state = state;
            end
        end

        else if(state == TRANS_PHASE1_st) begin
            if(phase1_time_count == high_time) begin
                next_state = TRANS_PHASE2_st;
            end
            else begin
                next_state = state;
            end
        end

        else if(state == TRANS_PHASE2_st) begin
            if(phase2_time_count == low_time) begin
                next_state = EVAL_INDEX_st;
            end
            else begin
                next_state = state;
            end
        end

        else if(state == EVAL_INDEX_st) begin
            if(index == 0) begin
                next_state = TRANS_RST_st;
            end
            else begin
                next_state = TRANS_PHASE1_st;
            end
        end

        else if(state == TRANS_RST_st) begin
            if(phase_rst_time_count == tReset) begin
                next_state = IDLE_st;
            end
            else begin
                next_state = state;
            end
        end

        // should never happen
        else begin
            next_state = IDLE_st;
        end
    end



    always@(posedge clk) begin
        if(rst) begin
            state <= IDLE_st;
        end
        else begin
            state <= next_state;
        end
    end



    
endmodule