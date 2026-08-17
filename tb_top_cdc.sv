
`timescale 1ns/1ps

module tb_top_register_cdc;

    //==========================================================
    // CLOCK / RESET
    //==========================================================

    reg sys_clk;
    reg pclk;
    reg presetn;
    reg sys_rst_n;


    //==========================================================
    // APB INTERFACE
    //==========================================================

    reg  [7:0]  paddr;
    reg         psel;
    reg         penable;
    reg         pwrite;
    reg  [31:0] pwdata;

    wire [31:0] prdata;
    wire        pready;
    wire        pslverr;


    //==========================================================
    // CONTROL OUTPUTS
    //==========================================================

    wire pre_fetch_en;
    wire mmu_timeout_enable;


    //==========================================================
    // SYS_CLK DOMAIN INPUTS
    //==========================================================

    reg ptw_timeout_event;

    reg instr_page_fault;
    reg mem_page_fault;

    reg instr_permission_fault;
    reg read_permission_fault;
    reg write_permission_fault;

    reg mem_addr_decode_error;
    reg mem_addr_read_slverr;
    reg mem_addr_write_slverr;

    reg instr_mem_addr_decode_error;

    reg [31:0] addr_error;
    reg [31:0] captured_instr_error_pc;


    //==========================================================
    // DUT
    //==========================================================

    top_register_cdc dut (

        //======================================================
        // CLOCK / RESET
        //======================================================

        .sys_clk                    (sys_clk),
        .pclk                       (pclk),
        .presetn                    (presetn),
        .sys_rst_n                  (sys_rst_n),

        //======================================================
        // APB
        //======================================================

        .paddr                      (paddr),
        .psel                       (psel),
        .penable                    (penable),
        .pwrite                     (pwrite),
        .pwdata                     (pwdata),

        .prdata                     (prdata),
        .pready                     (pready),
        .pslverr                    (pslverr),

        //======================================================
        // CONTROL
        //======================================================

        .pre_fetch_en               (pre_fetch_en),
        .mmu_timeout_enable         (mmu_timeout_enable),

        //======================================================
        // PULSE CDC INPUTS
        //======================================================

        .ptw_timeout_event          (ptw_timeout_event),
        .instr_page_fault           (instr_page_fault),
        .mem_page_fault             (mem_page_fault),

        //======================================================
        // LEVEL CDC INPUTS
        //======================================================

        .instr_permission_fault     (instr_permission_fault),
        .read_permission_fault      (read_permission_fault),
        .write_permission_fault     (write_permission_fault),

        //======================================================
        // MULTI-BIT CDC INPUTS
        //======================================================

        .mem_addr_decode_error      (mem_addr_decode_error),
        .mem_addr_read_slverr       (mem_addr_read_slverr),
        .mem_addr_write_slverr      (mem_addr_write_slverr),

        .instr_mem_addr_decode_error(instr_mem_addr_decode_error),

        .addr_error                 (addr_error),
        .captured_instr_error_pc    (captured_instr_error_pc)

    );
initial begin
    $shm_open("waves.shm");
    $shm_probe("AS");
end


    //==========================================================
    // SYS CLOCK
    // 100 MHz
    //==========================================================

    initial begin

        sys_clk = 1'b0;

        forever
            #5 sys_clk = ~sys_clk;

    end


    //==========================================================
    // PCLK
    // Different frequency from SYS_CLK
    //==========================================================

    initial begin

        pclk = 1'b0;

        forever
            #7 pclk = ~pclk;

    end


    //==========================================================
    // INITIAL VALUES
    //==========================================================

    initial begin

        // APB
        paddr   = 8'h00;
        psel    = 1'b0;
        penable = 1'b0;
        pwrite  = 1'b0;
        pwdata  = 32'h0000_0000;

        // Pulse CDC
        ptw_timeout_event = 1'b0;
        instr_page_fault  = 1'b0;
        mem_page_fault    = 1'b0;

        // Level CDC
        instr_permission_fault = 1'b0;
        read_permission_fault  = 1'b0;
        write_permission_fault = 1'b0;

        // Multi-bit CDC
        mem_addr_decode_error = 1'b0;
        mem_addr_read_slverr  = 1'b0;
        mem_addr_write_slverr = 1'b0;

        instr_mem_addr_decode_error = 1'b0;

        addr_error              = 32'h0000_0000;
        captured_instr_error_pc = 32'h0000_0000;

    end


    //==========================================================
    // MAIN TEST
    //==========================================================

    initial begin

        //======================================================
        // RESET
        //======================================================

        presetn = 1'b0;
        sys_rst_n = 1'b0;

        #50;

        presetn = 1'b1;
        sys_rst_n = 1'b1;

        $display("");
        $display("==============================================");
        $display(" RESET RELEASED");
        $display("==============================================");


        repeat(3) @(posedge pclk);


        //======================================================
        // TEST 1
        // APB WRITE CONTROL
        //
        // CONTROL = 0x00
        // WRITE    = 0x00000003
        //======================================================

        $display("");
        $display("==============================================");
        $display(" TEST 1 : APB WRITE CONTROL");
        $display("==============================================");

        @(negedge pclk);

        paddr   = 8'h00;
        pwdata  = 32'h0000_0003;
        pwrite  = 1'b1;
        psel    = 1'b1;
        penable = 1'b0;

        @(negedge pclk);

        penable = 1'b1;

        $display("[%0t] WRITE", $time);
        $display("paddr   = %02h", paddr);
        $display("pwdata  = %08h", pwdata);
        $display("pwrite  = %b", pwrite);
        $display("psel    = %b", psel);
        $display("penable = %b", penable);
        $display("pready  = %b", pready);
        $display("pslverr = %b", pslverr);

        @(negedge pclk);

        psel    = 1'b0;
        penable = 1'b0;
        pwrite  = 1'b0;

        @(posedge pclk);

        #1;

        $display("pre_fetch_en       = %b", pre_fetch_en);
        $display("mmu_timeout_enable = %b", mmu_timeout_enable);


        //======================================================
        // TEST 2
        // APB READ CONTROL
        //======================================================

        $display("");
        $display("==============================================");
        $display(" TEST 2 : APB READ CONTROL");
        $display("==============================================");

        @(negedge pclk);

        paddr   = 8'h00;
        pwrite  = 1'b0;
        psel    = 1'b1;
        penable = 1'b0;

        @(negedge pclk);

        penable = 1'b1;

        #1;

        $display("[%0t] READ", $time);
        $display("paddr   = %02h", paddr);
        $display("prdata  = %08h", prdata);
        $display("pready  = %b", pready);
        $display("pslverr = %b", pslverr);

        @(negedge pclk);

        psel    = 1'b0;
        penable = 1'b0;


        //======================================================
        // TEST 3
        // PTW TIMEOUT PULSE CDC
        //======================================================

        $display("");
        $display("==============================================");
        $display(" TEST 3 : PTW TIMEOUT PULSE CDC");
        $display("==============================================");

        @(negedge sys_clk);

        ptw_timeout_event = 1'b1;

        $display("[%0t] SYS_CLK : ptw_timeout_event = 1",
                 $time);

        @(negedge sys_clk);

        ptw_timeout_event = 1'b0;

        $display("[%0t] SYS_CLK : ptw_timeout_event = 0",
                 $time);

        // Wait for CDC
        repeat(8) @(posedge pclk);


        //======================================================
        // TEST 4
        // INSTRUCTION PAGE FAULT CDC
        //======================================================

        $display("");
        $display("==============================================");
        $display(" TEST 4 : INSTRUCTION PAGE FAULT CDC");
        $display("==============================================");

        @(negedge sys_clk);

        instr_page_fault = 1'b1;

        $display("[%0t] SYS_CLK : instr_page_fault = 1",
                 $time);

        @(negedge sys_clk);

        instr_page_fault = 1'b0;

        $display("[%0t] SYS_CLK : instr_page_fault = 0",
                 $time);

        repeat(8) @(posedge pclk);


        //======================================================
        // TEST 5
        // MEMORY PAGE FAULT CDC
        //======================================================

        $display("");
        $display("==============================================");
        $display(" TEST 5 : MEMORY PAGE FAULT CDC");
        $display("==============================================");

        @(negedge sys_clk);

        mem_page_fault = 1'b1;

        $display("[%0t] SYS_CLK : mem_page_fault = 1",
                 $time);

        @(negedge sys_clk);

        mem_page_fault = 1'b0;

        $display("[%0t] SYS_CLK : mem_page_fault = 0",
                 $time);

        repeat(8) @(posedge pclk);


        //======================================================
        // TEST 6
        // INSTRUCTION PERMISSION FAULT
        //======================================================

        $display("");
        $display("==============================================");
        $display(" TEST 6 : INSTRUCTION PERMISSION CDC");
        $display("==============================================");

        @(negedge sys_clk);

        instr_permission_fault = 1'b1;

        $display("[%0t] SYS_CLK : instr_permission_fault = 1",
                 $time);

        repeat(5) @(posedge pclk);

        @(negedge sys_clk);

        instr_permission_fault = 1'b0;

        repeat(5) @(posedge pclk);


        //======================================================
        // TEST 7
        // READ PERMISSION FAULT
        //======================================================

        $display("");
        $display("==============================================");
        $display(" TEST 7 : READ PERMISSION CDC");
        $display("==============================================");

        @(negedge sys_clk);

        read_permission_fault = 1'b1;

        $display("[%0t] SYS_CLK : read_permission_fault = 1",
                 $time);

        repeat(5) @(posedge pclk);

        @(negedge sys_clk);

        read_permission_fault = 1'b0;

        repeat(5) @(posedge pclk);


        //======================================================
        // TEST 8
        // WRITE PERMISSION FAULT
        //======================================================

        $display("");
        $display("==============================================");
        $display(" TEST 8 : WRITE PERMISSION CDC");
        $display("==============================================");

        @(negedge sys_clk);

        write_permission_fault = 1'b1;

        $display("[%0t] SYS_CLK : write_permission_fault = 1",
                 $time);

        repeat(5) @(posedge pclk);

        @(negedge sys_clk);

        write_permission_fault = 1'b0;

        repeat(5) @(posedge pclk);


        //======================================================
        // TEST 9
        // ADDRESS ERROR MULTI-BIT CDC
        //
        // DATA MUST BE STABLE BEFORE ERROR EVENT
        //======================================================

        $display("");
        $display("==============================================");
        $display(" TEST 9 : ADDRESS ERROR CDC");
        $display("==============================================");

        // Put data first
        addr_error = 32'h1234_5678;

        $display("[%0t] SYS_CLK DATA:",
                 $time);
        $display("addr_error = %08h",
                 addr_error);


        // Generate error event
        @(negedge sys_clk);

        mem_addr_decode_error = 1'b1;

        $display("[%0t] SYS_CLK EVENT:",
                 $time);
        $display("mem_addr_decode_error = 1",
                 $time);

        @(negedge sys_clk);

        mem_addr_decode_error = 1'b0;

        // Allow FIFO CDC to complete
        repeat(12) @(posedge pclk);


        //======================================================
        // TEST 10
        // READ ERROR ADDRESS
        //
        // ERROR_ADDR = 0x18
        //======================================================

        $display("");
        $display("==============================================");
        $display(" TEST 10 : READ ERROR ADDRESS");
        $display("==============================================");

        @(negedge pclk);

        paddr   = 8'h18;
        pwrite  = 1'b0;
        psel    = 1'b1;
        penable = 1'b0;

        @(negedge pclk);

        penable = 1'b1;

        #1;

        $display("[%0t] READ ERROR_ADDR",
                 $time);

        $display("paddr  = %02h", paddr);
        $display("prdata = %08h", prdata);
        $display("pready = %b", pready);
        $display("pslverr = %b", pslverr);

        @(negedge pclk);

        psel    = 1'b0;
        penable = 1'b0;


        //======================================================
        // TEST 11
        // READ ADDRESS DECODE ERROR STATUS
        //
        // ADDR_DECODE_ERR = 0x10
        //======================================================

        $display("");
        $display("==============================================");
        $display(" TEST 11 : READ ADDRESS ERROR STATUS");
        $display("==============================================");

        @(negedge pclk);

        paddr   = 8'h10;
        pwrite  = 1'b0;
        psel    = 1'b1;
        penable = 1'b0;

        @(negedge pclk);

        penable = 1'b1;

        #1;

        $display("[%0t] READ ADDR_DECODE_ERR",
                 $time);

        $display("paddr  = %02h", paddr);
        $display("prdata = %08h", prdata);
        $display("pslverr = %b", pslverr);

        @(negedge pclk);

        psel    = 1'b0;
        penable = 1'b0;


        //======================================================
        // TEST 12
        // INSTRUCTION ERROR PC MULTI-BIT CDC
        //======================================================

        $display("");
        $display("==============================================");
        $display(" TEST 12 : INSTRUCTION ERROR PC CDC");
        $display("==============================================");

        captured_instr_error_pc = 32'hCAFE_BABE;

        $display("[%0t] SYS_CLK DATA:",
                 $time);

        $display("captured_instr_error_pc = %08h",
                 captured_instr_error_pc);


        @(negedge sys_clk);

        instr_mem_addr_decode_error = 1'b1;

        $display("[%0t] SYS_CLK EVENT:",
                 $time);

        $display("instr_mem_addr_decode_error = 1",
                 $time);


        @(negedge sys_clk);

        instr_mem_addr_decode_error = 1'b0;


        // Wait for FIFO CDC
        repeat(12) @(posedge pclk);


        //======================================================
        // TEST 13
        // READ INSTRUCTION ERROR PC
        //
        // INSTR_ERROR_PC = 0x20
        //======================================================

        $display("");
        $display("==============================================");
        $display(" TEST 13 : READ INSTRUCTION ERROR PC");
        $display("==============================================");

        @(negedge pclk);

        paddr   = 8'h20;
        pwrite  = 1'b0;
        psel    = 1'b1;
        penable = 1'b0;

        @(negedge pclk);

        penable = 1'b1;

        #1;

        $display("[%0t] READ INSTR_ERROR_PC",
                 $time);

        $display("paddr  = %02h", paddr);
        $display("prdata = %08h", prdata);
        $display("pslverr = %b", pslverr);

        @(negedge pclk);

        psel    = 1'b0;
        penable = 1'b0;


        //======================================================
        // FINISH
        //======================================================

        repeat(5) @(posedge pclk);

        $display("");
        $display("==============================================");
        $display(" ALL APB + CDC TESTS COMPLETED");
        $display("==============================================");

        $finish;

    end


    //==========================================================
    // WAVEFORM
    //==========================================================

    initial begin

        $dumpfile("tb_top_register_cdc.vcd");
        $dumpvars(0, tb_top_register_cdc);

    end

endmodule
