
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

    // =========================================================
    // VGA
    // =========================================================

    wire hsync;
    wire vsync;
    wire video_active;

    wire [9:0] x;
    wire [9:0] y;

    hvsync_generator hvsync_gen (
        .clk        (clk),
        .reset      (!rst_n),
        .hsync      (hsync),
        .vsync      (vsync),
        .display_on (video_active),
        .hpos       (x),
        .vpos       (y)
    );

    // =========================================================
    // Pines
    //
    // ui_in[0] = fondo
    //            0 -> oscuro
    //            1 -> claro
    //
    // ui_in[1] = color letras
    //            0 -> azul
    //            1 -> rojo
    // =========================================================

    assign uio_out = 8'b0;
    assign uio_oe  = 8'b0;

    wire _unused_ok = &{ena, uio_in};

    // =========================================================
    // Contador de cuadros
    // =========================================================

    reg [11:0] frame_counter;

    always @(posedge clk) begin

        if (!rst_n) begin
            frame_counter <= 12'd0;
        end
        else if ((x == 10'd0) && (y == 10'd0)) begin
            frame_counter <= frame_counter + 12'd1;
        end

    end

    // =========================================================
    // PRIMER PATRON
    //
    // Corresponde al part == 0 del demo.
    //
    // Ya no tenemos:
    //   - part
    //   - otros patrones
    //   - fractal
    //   - zoom
    //   - title
    //
    // =========================================================

    wire signed [9:0] frame =
        $signed({1'b0, frame_counter[6:0]});

    wire signed [9:0] offset_x =
        frame >>> 1;

    wire signed [9:0] offset_y =
        frame;

    wire signed [9:0] center_x =
        10'sd320 + offset_x;

    wire signed [9:0] center_y =
        10'sd240 + offset_y;

    wire signed [9:0] p_x =
        $signed({1'b0, x}) - center_x;

    wire signed [9:0] p_y =
        $signed({1'b0, y}) - center_y;

    // =========================================================
    // Generacion del patron de ondas
    // =========================================================

    reg signed [17:0] r1;
    reg signed [18:0] r2;

    wire signed [19:0] r =
          2 * (r1 - center_y * 2)
        + r2
        - center_x * 2
        + 2;

    always @(posedge clk) begin

        if (!rst_n) begin

            r1 <= 18'sd0;
            r2 <= 19'sd0;

        end
        else begin

            if (!vsync) begin
                r1 <= 18'sd0;
                r2 <= 19'sd0;
            end

            if (video_active && (y == 10'd0)) begin

                if (x < center_y)
                    r1 <= r1 + center_y;

            end
            else if (x == 10'd640) begin

                r2 <= 19'sd102400;

            end
            else if (x > 10'd640) begin

                if ((x - 10'd640) <= offset_x)
                    r2 <= r2 + 19'sd640 + offset_x;

            end
            else if (video_active && (x == 10'd0)) begin

                r1 <= r1 + (p_y <<< 1) + 1;

            end
            else if (video_active) begin

                r2 <= r2 + (p_x <<< 1) + 1;

            end

        end

    end

    // =========================================================
    // Primer patron del demo
    // =========================================================

    wire signed [22:0] dot =
        (r * (10'sd128 - frame))
        >>> (9 + ((frame[6:4] + 1) >>> 1));

    wire [15:0] dot_sq =
        dot[7:0] * dot[7:0];

    wire signed [22:0] dot2 =
        (dot_sq * frame) >>> 15;

    // Primer patron:
    //
    // mode_a = 1
    // mode_b = 1
    //
    // del demo original.
    //
    wire signed [9:0] stripes_a =
        p_y - (p_x >>> 1);

    wire signed [9:0] stripes_b =
        p_y * (frame[7:5] + 1'b1)
        - p_x * (frame[6:5] + 1'b1);

    wire signed [9:0] stripes =
        stripes_a + stripes_b;

    wire [7:0] pattern =
        dot2[7:0] + stripes[7:0];

    // =========================================================
    // Letras CNMN - IPN
    // =========================================================

    wire letter_pixel;

    letters text_letters (
        .x         (x),
        .y         (y),
        .enable    (video_active),
        .color_sel (ui_in[1]),
        .pixel     (letter_pixel)
    );

    // =========================================================
    // Fondo
    //
    // Primer patron convertido a niveles de gris.
    //
    // ui_in[0] = 0 -> fondo normal
    // ui_in[0] = 1 -> fondo invertido
    // =========================================================

    wire [1:0] pattern_level =
        pattern[7:6];

    wire [1:0] bg_level =
        ui_in[0] ? ~pattern_level : pattern_level;

    // =========================================================
    // RGB
    // =========================================================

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

            // -----------------------------------------------
            // Letras
            //
            // ui_in[1] = 0 -> azul
            // ui_in[1] = 1 -> rojo
            // -----------------------------------------------

            if (ui_in[1]) begin

                R = 2'b11;
                G = 2'b00;
                B = 2'b00;

            end
            else begin

                R = 2'b00;
                G = 2'b00;
                B = 2'b11;

            end

        end
        else begin

            // -----------------------------------------------
            // Fondo
            // -----------------------------------------------

            R = bg_level;
            G = bg_level;
            B = bg_level;

        end

    end

    // =========================================================
    // Salida VGA
    // =========================================================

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

