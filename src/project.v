`default_nettype none

module tt_um_vga_logo (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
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
        .reset      (~rst_n),
        .hsync      (hsync),
        .vsync      (vsync),
        .display_on (video_active),
        .hpos       (x),
        .vpos       (y)
    );


    // =========================================================
    // FRAME COUNTER
    // =========================================================

    reg [11:0] frame_counter;

    always @(posedge clk) begin
        if (~rst_n) begin
            frame_counter <= 12'd0;
        end
        else begin
            if (x == 10'd0 && y == 10'd0)
                frame_counter <= frame_counter + 1'b1;
        end
    end


    // =========================================================
    // DROP / TUNNEL
    // =========================================================

    // En el código original:
    //
    // frame = frame_counter[6:0]
    // offset_x = frame/2
    // offset_y = frame
    // center_x = 320 + offset_x
    // center_y = 240 + offset_y
    //
    // Se conserva exactamente esta lógica.

    wire signed [9:0] frame;
    wire signed [9:0] offset_x;
    wire signed [9:0] offset_y;
    wire signed [9:0] center_x;
    wire signed [9:0] center_y;

    assign frame    = $signed({3'b000, frame_counter[6:0]});
    assign offset_x = frame / 2;
    assign offset_y = frame;

    assign center_x = 10'sd320 + offset_x;
    assign center_y = 10'sd240 + offset_y;


    wire signed [9:0] p_x;
    wire signed [9:0] p_y;

    assign p_x = $signed({1'b0,x}) - center_x;

    assign p_y = $signed({1'b0,y}) - center_y;


    // =========================================================
    // CALCULO DE r = p_x^2 + p_y^2
    // =========================================================

    reg signed [17:0] r1;
    reg signed [18:0] r2;

    wire signed [19:0] r;

    assign r =
        2 * (r1 - center_y * 2)
        + r2
        - center_x * 2
        + 2;


    always @(posedge clk) begin

        if (~rst_n) begin
            r1 <= 0;
            r2 <= 0;
        end
        else begin

            if (~vsync) begin
                r1 <= 0;
                r2 <= 0;
            end

            // Exactamente la estrategia utilizada
            // en el código original para evitar
            // multiplicaciones completas.

            if (video_active && y == 0) begin

                if (x < center_y)
                    r1 <= r1 + center_y;

            end

            else if (x == 640) begin

                r2 <= 320 * 320;

            end

            else if (x > 640) begin

                if (x - 640 <= offset_x)
                    r2 <= r2 + 2 * 320 + offset_x;

            end

            else if (video_active && x == 0) begin

                r1 <= r1 + 2 * p_y + 1;

            end

            else if (video_active) begin

                r2 <= r2 + 2 * p_x + 1;

            end

        end

    end


    // =========================================================
    // DOT
    // =========================================================

    wire signed [22:0] dot;

    assign dot =
        (r * (128 - frame))
        >> (9 + ((frame[6:4] + 1) >> 1));


    wire [15:0] dot_sq;

    assign dot_sq =
        dot[7:0] * dot[7:0];


    // En el demo original:
    //
    // zoom_mode = part == 5 | part == 6
    //
    // Para nosotros usamos el modo túnel, por lo que:
    // zoom_mode = 0

    wire signed [22:0] dot2;

    assign dot2 =
        (dot_sq * frame) >> 15;


    // =========================================================
    // STRIPES
    // =========================================================

    // Esta es la parte que produce las ondas/estelas
    // del código original.

    // En el modo túnel:
    //
    // mode_a = 0
    // mode_b = 0
    //
    // pero el efecto de túnel conserva dot2 + stripes.

    wire [7:0] stripes;

    assign stripes =
        p_y * 1'b0
        - p_x / 2 * 1'b0
        + p_y * 1'b0
        - p_x * 1'b0;


    // =========================================================
    // OUTPUT DEL EFECTO
    // =========================================================

    // Modo 3 del código original:
    //
    // { |out[7:6] ? {4'b11_00, dot[6:5]} : out[5:4] }

    wire [7:0] out;

    assign out = dot2 + stripes;


    // =========================================================
    // RGB
    // =========================================================

    reg [1:0] R;
    reg [1:0] G;
    reg [1:0] B;


    always @(*) begin

        // -----------------------------------------------------
        // BACKGROUND
        // -----------------------------------------------------

        if (ui_in[1] == 1'b0) begin

            // Fondo claro
            if (|out[7:6]) begin

                R = 2'b11;
                G = 2'b00;
                B = dot[6:5];

            end
            else begin

                R = out[5:4];
                G = out[5:4];
                B = out[5:4];

            end

        end

        else begin

            // Fondo oscuro
            if (|out[7:6]) begin

                R = 2'b00;
                G = 2'b00;
                B = dot[6:5];

            end
            else begin

                R = out[5:4];
                G = out[5:4];
                B = out[5:4];

            end

        end


        // -----------------------------------------------------
        // IPN
        // -----------------------------------------------------

        if (video_active &&
            inside_logo &&
            pixel_code == 2'b01) begin

            R = 2'b11;
            G = 2'b00;
            B = 2'b00;

        end

    end


    // =========================================================
    // IPN ROM
    // =========================================================

    localparam [9:0] LOGO_X = 64;
    localparam [9:0] LOGO_Y = 80;
    localparam [9:0] LOGO_W = 512;
    localparam [9:0] LOGO_H = 320;

    wire inside_logo;

    assign inside_logo =
        (x >= LOGO_X) &&
        (x <  LOGO_X + LOGO_W) &&
        (y >= LOGO_Y) &&
        (y <  LOGO_Y + LOGO_H);


    wire [6:0] logo_x;
    wire [6:0] logo_y;

    assign logo_x =
        inside_logo ?
        ((x - LOGO_X) >> 2) :
        7'd0;

    assign logo_y =
        inside_logo ?
        ((y - LOGO_Y) >> 2) :
        7'd0;


    wire [1:0] pixel_code;

    logo_rom rom (
        .x          (logo_x),
        .y          (logo_y),
        .pixel_code (pixel_code)
    );


    // =========================================================
    // VGA OUTPUT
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


    // =========================================================
    // UNUSED IO
    // =========================================================

    assign uio_out = 8'b0;
    assign uio_oe  = 8'b0;

    wire _unused_ok;

    assign _unused_ok =
        &{ena, ui_in[0], uio_in};

endmodule

`default_nettype wire

