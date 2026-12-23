`timescale 1ns / 1ps

module cic_tb_990;
    parameter IN_WIDTH = 2;
    parameter OUT_WIDTH = 20;
    parameter N = 3;
    parameter M = 1;
    parameter R = 2048;
    parameter SAMPLE_COUNT = 4096026;
    parameter INPUT_FILE = "hz990.mem";
    parameter CIC_FILE = "cic2048_990.txt";
    parameter FIR_FILE = "fir2048_990.txt";
    parameter COEFF_FILE = "fir_coeffs_q144.hex";

    reg data [0:SAMPLE_COUNT-1];
    reg clk, reset;
    reg signed [IN_WIDTH-1:0] bits;

    wire signed [OUT_WIDTH-1:0] cicout;
    wire outready;
    wire signed [OUT_WIDTH-1:0] firout;
    wire firready;

    integer i, cic_count, fir_count;
    integer fd_in, fd_cic, fd_fir, fd_check, fd_coeff_check;
    reg input_done;

    initial begin
        fd_check = $fopen(INPUT_FILE, "r");
        if (fd_check == 0) begin
            $display("ERROR: Cannot open input file: %s", INPUT_FILE);
            $finish;
        end
        $fclose(fd_check);
        $display("Input file: %s", INPUT_FILE);
        $readmemh(INPUT_FILE, data);

        fd_coeff_check = $fopen(COEFF_FILE, "r");
        if (fd_coeff_check == 0) begin
            $display("ERROR: Cannot open coefficient file: %s", COEFF_FILE);
            $finish;
        end
        $fclose(fd_coeff_check);
        $display("Coefficient file: %s", COEFF_FILE);
    end

    initial clk = 1'b0;
    always #122.0703125 clk = ~clk;

    initial begin
        reset = 1'b1;
        bits = 0;
        i = 0;
        cic_count = 0;
        fir_count = 0;
        input_done = 1'b0;

        fd_in = $fopen("bits_990.txt", "w");
        fd_cic = $fopen(CIC_FILE, "w");
        fd_fir = $fopen(FIR_FILE, "w");
        if (fd_in == 0 || fd_cic == 0 || fd_fir == 0) begin
            $display("ERROR: Could not open output log files.");
            $finish;
        end

        $display("============================================");
        $display("CIC + FIR TESTBENCH");
        $display("Tone: 990 Hz");
        $display("Input file: %s", INPUT_FILE);
        $display("CIC output: %s", CIC_FILE);
        $display("FIR output: %s", FIR_FILE);
        $display("Parameters: N=%0d M=%0d R=%0d", N, M, R);
        $display("============================================");

        repeat (4) @(negedge clk);
        #1 reset = 1'b0;
    end

    // Preserve the provided testbench's alternating signed 2-bit input encoding.
    always @(negedge clk) begin
        if (reset) begin
            bits <= 0;
        end else if (i < SAMPLE_COUNT) begin
            if ((i % 2) == 0)
                bits <= {1'b0, data[i]};
            else
                bits <= {2{data[i]}};
            i <= i + 1;
        end else begin
            bits <= 0;
            input_done <= 1'b1;
        end
    end

    CIC_desimation_filter #(
        .in_width(IN_WIDTH), .N(N), .M(M), .R(R),
        .input_signed(1), .out_width(OUT_WIDTH)
    ) cic (
        .clk(clk), .rst(reset), .data_in(bits),
        .data_out(cicout), .data_valid(outready)
    );

    FIR #(
        .in_width(OUT_WIDTH), .out_width(OUT_WIDTH),
        .taps(65), .coeff_width(18), .frac_width(14),
        .coeff_file(COEFF_FILE)
    ) fir1 (
        .clk(clk), .rst(reset), .data_in(cicout),
        .valid_data_in(outready), .data_out(firout),
        .data_valid_out(firready)
    );

    always @(posedge clk) begin
        #1;
        if (!reset && !input_done)
            $fwrite(fd_in, "%0d\n", $signed(bits));
        if (!reset && outready) begin
            $fwrite(fd_cic, "%0d\n", $signed(cicout));
            cic_count = cic_count + 1;
        end
        if (!reset && firready) begin
            $fwrite(fd_fir, "%0d\n", $signed(firout));
            fir_count = fir_count + 1;
        end
    end

    initial begin
        wait(input_done == 1'b1);
        repeat (4) @(posedge clk);
        #2;
        $fclose(fd_in);
        $fclose(fd_cic);
        $fclose(fd_fir);
        $display("--------------------------------------------");
        $display("Simulation completed for 990 Hz.");
        $display("Input samples: %0d", i);
        $display("Valid CIC samples: %0d", cic_count);
        $display("Valid FIR samples: %0d", fir_count);
        $display("CIC output: %s", CIC_FILE);
        $display("FIR output: %s", FIR_FILE);
        $display("--------------------------------------------");
        $finish;
    end
endmodule
