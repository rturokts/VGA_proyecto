`default_nettype none

module tt_um_vga_logo (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_oe,
    output wire [7:0] uio_out,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);

    wire hsync;
    wire vsync;
    wire video_active;

    wire [9:0] x;
    wire [9:0] y;

    // ------------------------------------------------
    // VGA sync
    // ------------------------------------------------
    hvsync_generator hvsync_gen (
        .clk        (clk),
        .reset      (!rst_n),
        .hsync      (hsync),
        .vsync      (vsync),
        .display_on (video_active),
        .hpos       (x),
        .vpos       (y)
    );

    assign uio_out = 8'b0;
    assign uio_oe  = 8'b0;

    wire _unused_ok = &{ena, uio_in};

    // ------------------------------------------------
    // Frame counter
    // ------------------------------------------------
    reg [7:0] frame_counter;

    always @(posedge clk) begin
        if (!rst_n)
            frame_counter <= 8'd0;
        else if ((x == 10'd0) && (y == 10'd0))
            frame_counter <= frame_counter + 8'd1;
    end

    // ------------------------------------------------
    // WAVE PATTERN
    // ------------------------------------------------
    //
    // Se usan solamente sumas y bits:
    // no hay multiplicadores ni divisiones.
    //
    wire [5:0] wave_x;
    wire [5:0] wave_y;
    wire [5:0] wave_phase;

    assign wave_x = x[8:3];
    assign wave_y = y[8:3];

    assign wave_phase =
        wave_x + wave_y + frame_counter[5:0];

    // 4 niveles de intensidad
    wire [1:0] wave_level = wave_phase[5:4];

    // ------------------------------------------------
    // Color de las ondas
    // ui_in[0] = 0 -> azul
    // ui_in[0] = 1 -> rojo
    // ------------------------------------------------
    reg [1:0] wave_R;
    reg [1:0] wave_G;
    reg [1:0] wave_B;

    always @(*) begin

        if (ui_in[0]) begin
            // Rojo
            wave_R = wave_level;
            wave_G = 2'b00;
            wave_B = 2'b00;
        end
        else begin
            // Azul
            wave_R = 2'b00;
            wave_G = 2'b00;
            wave_B = wave_level;
        end

    end

    // ------------------------------------------------
    // Letras
    // ------------------------------------------------
    wire letter_pixel;

    letters text_letters (
        .x         (x),
        .y         (y),
        .enable    (video_active),
        .color_sel (ui_in[1]),
        .pixel     (letter_pixel)
    );

    // ------------------------------------------------
    // RGB
    // ------------------------------------------------
    reg [1:0] R;
    reg [1:0] G;
    reg [1:0] B;

    always @(*) begin

        if (!video_active) begin

            R = 2'b00;
            G = 2'b00;
            B = 2'b00;

        end

        else if (letter_pixel) begin

            // Color de las letras
            if (ui_in[1]) begin
                // Rojo
                R = 2'b11;
                G = 2'b00;
                B = 2'b00;
            end
            else begin
                // Azul
                R = 2'b00;
                G = 2'b00;
                B = 2'b11;
            end

        end

        else begin

            // Ondas
            R = wave_R;
            G = wave_G;
            B = wave_B;

        end

    end

    // ------------------------------------------------
    // VGA output
    // ------------------------------------------------
    assign uo_out = {
        hsync,
        B[0],
        G[0],
        R[0],
        vsync,
        B[1],
        G[1],
        R[1]
    };

endmodule

`default_nettype wire


endmodule

`default_nettype wire

