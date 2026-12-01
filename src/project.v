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

    wire hsync;
    wire vsync;
    wire video_active;
    wire [9:0] pix_x;
    wire [9:0] pix_y;

    // ============================================================
    // VGA synchronization
    // ============================================================

    hvsync_generator vga_sync_gen (
        .clk        (clk),
        .reset      (!rst_n),
        .hsync      (hsync),
        .vsync      (vsync),
        .display_on (video_active),
        .hpos       (pix_x),
        .vpos       (pix_y)
    );

    // ============================================================
    // CONTROLES
    // ============================================================
    //
    // ui_in[0] = seleccion del logo
    //           0 -> primer logo
    //           1 -> segundo logo
    //
    // ui_in[1] = color de fondo
    //           0 -> blanco
    //           1 -> negro
    //
    // Los demas bits de ui_in quedan libres por ahora.
    // ============================================================

    // ============================================================
    // LOGO
    // ============================================================
    //
    // logo_rom.v contiene los DOS logos.
    //
    // 128 x 80 pixels, mostrados a 4x:
    // 512 x 320 pixels.
    //
    // Posicion centrada en 640 x 480.
    // ============================================================

    localparam [9:0] LOGO_X = 64;
    localparam [9:0] LOGO_Y = 80;
    localparam [9:0] LOGO_W = 512;
    localparam [9:0] LOGO_H = 320;

    wire inside_logo;

    assign inside_logo =
        (pix_x >= LOGO_X) &&
        (pix_x <  LOGO_X + LOGO_W) &&
        (pix_y >= LOGO_Y) &&
        (pix_y <  LOGO_Y + LOGO_H);

    wire [6:0] logo_x;
    wire [6:0] logo_y;

    // 4x enlargement
    assign logo_x = inside_logo ? ((pix_x - LOGO_X) >> 2) : 7'd0;
    assign logo_y = inside_logo ? ((pix_y - LOGO_Y) >> 2) : 7'd0;

    wire [1:0] pixel_code;

    // IMPORTANTE:
    // La definicion de los dos logos esta en logo_rom.v.
    // No se redefine aqui.
    logo_rom logos (
        .logo_sel   (ui_in[0]),
        .x          (logo_x),
        .y          (logo_y),
        .pixel_code (pixel_code)
    );

    // ============================================================
    // COLORES RGB
    // ============================================================

    reg [1:0] R;
    reg [1:0] G;
    reg [1:0] B;

    always @(*) begin

        // Fondo:
        // ui_in[1] = 0 -> blanco
        // ui_in[1] = 1 -> negro
        if (ui_in[1] == 1'b0) begin
            R = 2'b11;
            G = 2'b11;
            B = 2'b11;
        end
        else begin
            R = 2'b00;
            G = 2'b00;
            B = 2'b00;
        end

        // Los colores del logo conservan los 2 bits por canal.
        if (video_active && inside_logo) begin

            case (pixel_code)

                2'b01: begin
                    // Color primario
                    if (ui_in[0] == 1'b0) begin
                        // Primer logo: verde
                        R = 2'b00;
                        G = 2'b11;
                        B = 2'b00;
                    end
                    else begin
                        // Segundo logo: azul
                        R = 2'b00;
                        G = 2'b00;
                        B = 2'b11;
                    end
                end

                2'b10: begin
                    // Color secundario: azul
                    R = 2'b00;
                    G = 2'b00;
                    B = 2'b11;
                end

                default: begin
                    // Conserva el color de fondo
                end

            endcase
        end
    end

    // ============================================================
    // SALIDA VGA
    // ============================================================
    //
    // Los 2 bits de cada color van directamente a uo_out.
    // No se convierten a 1 bit.
    //
    // uo_out[7] = HSYNC
    // uo_out[6] = B0
    // uo_out[5] = G0
    // uo_out[4] = R0
    // uo_out[3] = VSYNC
    // uo_out[2] = B1
    // uo_out[1] = G1
    // uo_out[0] = R1
    // ============================================================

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

    assign uio_out = 8'b0;
    assign uio_oe  = 8'b0;
    wire _unused = &{ena 1'b0};
endmodule


