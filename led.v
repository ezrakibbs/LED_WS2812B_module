// WS2812E LED module
// excepts 24 bit data; 8 bits green, 8 bits red, 8 bits blue
// Order
//  - G7, G6, G5...... R7, R6, R5...... B2, B1, B0
//  - G7 is sent first and then B0 is sent last


// tod o 
// - add led count 0-300 variable to state machine to update all 300 leds
// - add logic to determine which region/color we display based on mapping ROM

module LED_CTRL(
    input clk,
    input rst,
    output reg data
    );

    // assumming 125MHz clock => 8ns clock period
    // time requirements from WS2812E datasheet
    localparam t0H = 40;        // 320ns / 8ns
    localparam t0L = 119;       // 952ns / 8ns
    localparam t1H = 119;       // 952ns / 8ns
    localparam t1L = 119;       // 952ns / 8ns
    localparam tReset = 65000;  // 520us / 8ns (minimum 280us)
    
    localparam total_LEDs = 300;        // 300 leds on strip
    localparam led_data_bits = 24;    // 24 bits
    localparam total_data_length = total_LEDs * led_data_bits;
    // states for LED mapping
    localparam OFF_st   = 0,
               LEFT_st  = 1,
               TOP_st   = 2,
               RIGHT_st = 3,
               BOTTM_st = 4;

    reg [2:0] led_mapping[0 : total_LEDs-1];
    initial begin
        $readmemh("led_mapping.mem", led_mapping);
    end
    function integer clog2;
        input integer value;
        integer i;
        begin
            value = value - 1;
            for (i = 0; value > 0; i = i + 1)
                value = value >> 1;
            clog2 = i;
        end
    endfunction

    localparam total_LEDs_width = clog2(total_LEDs);
    localparam led_data_bits_width = clog2(led_data_bits);

    // LED refresh rate
    localparam refresh_rate = 125000000;    // 1 second

    // states for one-wire communication for LEDs
    localparam IDLE_st = 0,
               TRANS_PHASE1_st = 1,
               TRANS_PHASE2_st = 2,
               EVAL_INDEX_st = 3,
               TRANS_RST_st = 4;

    // new transmission
    reg start_transmission;
    reg [26:0] idle_time_count;
    reg flip_color;
    always@(posedge clk) begin
        if(rst) begin
            start_transmission <= 0;
            idle_time_count <= 0;
            flip_color <= 0;
        end
        else begin
            if(state == IDLE_st) begin
                idle_time_count <= idle_time_count + 1;
                if((idle_time_count == refresh_rate)) begin
                    start_transmission <= 1;
                    flip_color <= ~flip_color;
                end
            end
            else begin
                idle_time_count <= 0;
                start_transmission <= 0;
            end
        end
    end


    reg [led_data_bits_width-1:0] bit_index;
    reg [total_LEDs_width-1:0] led_index;
    reg [6:0] phase1_time_count;
    reg [6:0] phase2_time_count;
    reg [15:0] phase_rst_time_count;
    reg [2:0] state;
    reg [2:0] next_state;
    always@(posedge clk) begin
        if(rst || (state == IDLE_st)) begin
            bit_index <= led_data_bits - 1;
            led_index <= 0;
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
                if(bit_index > 0) begin
                    bit_index <= bit_index - 1;
                end
                else if(bit_index == 0) begin
                    bit_index <= led_data_bits - 1;
                    if(led_index < (total_LEDs-1)) begin
                        led_index <= led_index + 1;
                    end
                end
            end
            else if(state == TRANS_RST_st) begin
                data <= 0;
                phase_rst_time_count <= phase_rst_time_count + 1;
            end
        end
    end


    wire [led_data_bits-1:0] off_val;
    wire [led_data_bits-1:0] left_val;
    wire [led_data_bits-1:0] top_val;
    wire [led_data_bits-1:0] right_val;
    wire [led_data_bits-1:0] bottom_val;
    reg [led_data_bits-1:0] display_val;
    assign off_val      = 24'b0000_0000_0000_0000_0000_0000;    // off
    assign left_val     = 24'b1111_1111_0000_0000_0000_0000;    // green
    assign top_val      = 24'b0000_0000_1111_1111_0000_0000;    // red
    assign right_val    = 24'b0000_0000_0000_0000_1111_1111;    // blue
    assign bottom_val   = 24'b1111_1111_1111_1111_0000_0000;    // yellow
    
    always@(*) begin
        if(flip_color) begin
            display_val = off_val;
        end
        else begin
            if(led_mapping[led_index] == OFF_st) begin
                display_val = off_val;
            end

            else if(led_mapping[led_index] == LEFT_st) begin
                display_val = left_val;
            end

            else if(led_mapping[led_index] == TOP_st) begin
                display_val = top_val;
            end

            else if(led_mapping[led_index] == RIGHT_st) begin
                display_val = right_val;
            end

            else if(led_mapping[led_index] == BOTTM_st) begin
                display_val = bottom_val;
            end

            else begin
                display_val = off_val;
            end
        end
    end


    // next state logic
    wire [6:0] high_time;
    wire [6:0] low_time;
    assign high_time = display_val[bit_index] ? t1H : t0H;
    assign low_time= display_val[bit_index] ? t1L : t0L;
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
            if((led_index == (total_LEDs-1)) && (bit_index == 0)) begin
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