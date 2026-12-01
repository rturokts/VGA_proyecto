
module letters (
    input  wire [9:0] x,
    input  wire [9:0] y,
    input  wire       enable,
    input  wire       color_sel,
    output reg        pixel
);

    // =========================================================
    // Texto: CNMN - IPN
    //
    // 10 posiciones:
    //
    // 0 = C
    // 1 = N
    // 2 = M
    // 3 = N
    // 4 = espacio
    // 5 = -
    // 6 = espacio
    // 7 = I
    // 8 = P
    // 9 = N
    //
    // Cada posicion:
    //   40 pixeles de letra
    //   8 pixeles de separacion
    //
    // Total:
    //   10 x 48 = 480 pixeles
    // =========================================================

    localparam [9:0] TEXT_X = 10'd80;
    localparam [9:0] TEXT_Y = 10'd212;
    localparam [9:0] TEXT_W = 10'd480;

    wire inside_text;

    assign inside_text =
        enable &&
        (x >= TEXT_X) &&
        (x < TEXT_X + TEXT_W) &&
        (y >= TEXT_Y) &&
        (y < TEXT_Y + 10'd56);

    // =========================================================
    // Coordenadas locales
    // =========================================================

    wire [9:0] local_x =
        x - TEXT_X;

    wire [9:0] local_y =
        y - TEXT_Y;

    // =========================================================
    // Seleccion del caracter
    //
    // Cada posicion ocupa 48 pixeles.
    // =========================================================

    reg [3:0] char_index;

    always @(*) begin

        if (local_x < 10'd48)
            char_index = 4'd0;

        else if (local_x < 10'd96)
            char_index = 4'd1;

        else if (local_x < 10'd144)
            char_index = 4'd2;

        else if (local_x < 10'd192)
            char_index = 4'd3;

        else if (local_x < 10'd240)
            char_index = 4'd4;

        else if (local_x < 10'd288)
            char_index = 4'd5;

        else if (local_x < 10'd336)
            char_index = 4'd6;

        else if (local_x < 10'd384)
            char_index = 4'd7;

        else if (local_x < 10'd432)
            char_index = 4'd8;

        else
            char_index = 4'd9;

    end

    // =========================================================
    // Inicio horizontal de cada caracter
    // =========================================================

    reg [9:0] char_start;

    always @(*) begin

        case (char_index)

            4'd0: char_start = 10'd0;
            4'd1: char_start = 10'd48;
            4'd2: char_start = 10'd96;
            4'd3: char_start = 10'd144;
            4'd4: char_start = 10'd192;
            4'd5: char_start = 10'd240;
            4'd6: char_start = 10'd288;
            4'd7: char_start = 10'd336;
            4'd8: char_start = 10'd384;
            4'd9: char_start = 10'd432;

            default:
                char_start = 10'd0;

        endcase

    end

    // =========================================================
    // Coordenadas dentro del caracter
    // =========================================================

    wire [9:0] char_x_full =
        local_x - char_start;

    wire [2:0] char_x =
        char_x_full[5:3];

    wire [2:0] char_y =
        local_y[5:3];

    // =========================================================
    // Fuente 5 x 7
    // =========================================================

    reg [4:0] glyph;

    always @(*) begin

        glyph = 5'b00000;

        case (char_index)

            // -------------------------------------------------
            // C
            // -------------------------------------------------

            4'd0: begin
                case (char_y)
                    3'd0: glyph = 5'b01110;
                    3'd1: glyph = 5'b10001;
                    3'd2: glyph = 5'b10000;
                    3'd3: glyph = 5'b10000;
                    3'd4: glyph = 5'b10000;
                    3'd5: glyph = 5'b10001;
                    3'd6: glyph = 5'b01110;
                    default: glyph = 5'b00000;
                endcase
            end

            // -------------------------------------------------
            // N
            // -------------------------------------------------

            4'd1: begin
                case (char_y)
                    3'd0: glyph = 5'b10001;
                    3'd1: glyph = 5'b11001;
                    3'd2: glyph = 5'b10101;
                    3'd3: glyph = 5'b10011;
                    3'd4: glyph = 5'b10001;
                    3'd5: glyph = 5'b10001;
                    3'd6: glyph = 5'b10001;
                    default: glyph = 5'b00000;
                endcase
            end

            // -------------------------------------------------
            // M
            // -------------------------------------------------

            4'd2: begin
                case (char_y)
                    3'd0: glyph = 5'b10001;
                    3'd1: glyph = 5'b11011;
                    3'd2: glyph = 5'b10101;
                    3'd3: glyph = 5'b10101;
                    3'd4: glyph = 5'b10001;
                    3'd5: glyph = 5'b10001;
                    3'd6: glyph = 5'b10001;
                    default: glyph = 5'b00000;
                endcase
            end

            // -------------------------------------------------
            // N
            // -------------------------------------------------

            4'd3: begin
                case (char_y)
                    3'd0: glyph = 5'b10001;
                    3'd1: glyph = 5'b11001;
                    3'd2: glyph = 5'b10101;
                    3'd3: glyph = 5'b10011;
                    3'd4: glyph = 5'b10001;
                    3'd5: glyph = 5'b10001;
                    3'd6: glyph = 5'b10001;
                    default: glyph = 5'b00000;
                endcase
            end

            // -------------------------------------------------
            // ESPACIO
            // -------------------------------------------------

            4'd4:
                glyph = 5'b00000;

            // -------------------------------------------------
            // -
            // -------------------------------------------------

            4'd5: begin
                case (char_y)
                    3'd3: glyph = 5'b11111;
                    default: glyph = 5'b00000;
                endcase
            end

            // -------------------------------------------------
            // ESPACIO
            // -------------------------------------------------

            4'd6:
                glyph = 5'b00000;

            // -------------------------------------------------
            // I
            // -------------------------------------------------

            4'd7: begin
                case (char_y)
                    3'd0: glyph = 5'b11111;
                    3'd1: glyph = 5'b00100;
                    3'd2: glyph = 5'b00100;
                    3'd3: glyph = 5'b00100;
                    3'd4: glyph = 5'b00100;
                    3'd5: glyph = 5'b00100;
                    3'd6: glyph = 5'b11111;
                    default: glyph = 5'b00000;
                endcase
            end

            // -------------------------------------------------
            // P
            // -------------------------------------------------

            4'd8: begin
                case (char_y)
                    3'd0: glyph = 5'b11110;
                    3'd1: glyph = 5'b10001;
                    3'd2: glyph = 5'b10001;
                    3'd3: glyph = 5'b11110;
                    3'd4: glyph = 5'b10000;
                    3'd5: glyph = 5'b10000;
                    3'd6: glyph = 5'b10000;
                    default: glyph = 5'b00000;
                endcase
            end

            // -------------------------------------------------
            // N FINAL
            // -------------------------------------------------

            4'd9: begin
                case (char_y)
                    3'd0: glyph = 5'b10001;
                    3'd1: glyph = 5'b11001;
                    3'd2: glyph = 5'b10101;
                    3'd3: glyph = 5'b10011;
                    3'd4: glyph = 5'b10001;
                    3'd5: glyph = 5'b10001;
                    3'd6: glyph = 5'b10001;
                    default: glyph = 5'b00000;
                endcase
            end

            default:
                glyph = 5'b00000;

        endcase

    end

    // =========================================================
    // Pixel de la letra
    // =========================================================

    always @(*) begin

        if (inside_text &&
            (char_x_full < 10'd40))
            pixel = glyph[4 - char_x];

        else
            pixel = 1'b0;

    end

endmodule


