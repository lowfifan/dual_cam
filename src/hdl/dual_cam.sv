module dual_cam (
    input logic sys_clk_p,
    input logic sys_clk_n,
    input logic sys_rst_n,
    output logic [1:0] led
);

    reg     [27:0]  cnt         ;//0.25s counter
    wire            add_cnt     ;
    wire            end_cnt     ;


    IBUFDS diff_clock
(
    .I (sys_clk_p),         
    .IB(sys_clk_n),    
    .O (sys_clk)       
); 
    //--------------------cnt--------------------
    always @(posedge sys_clk or negedge sys_rst_n)begin
        if(sys_rst_n==1'b0)begin
            cnt <= 'd0;
        end
        else if(add_cnt)begin
            if(end_cnt)
                cnt <= 'd0;
            else
                cnt <= cnt + 1'b1;
        end
    end

    assign add_cnt = 1;       
    assign end_cnt = add_cnt && cnt== 100_000_000 - 1;   


    //--------------------led--------------------
    always  @(posedge sys_clk or negedge sys_rst_n)begin
        if(sys_rst_n==1'b0)begin
            led <= 2'b10;//reset state
        end
        else if(end_cnt)begin
            led <= {led[0],led[1]};
        end
        else begin
            led <= led; //keep the state
        end
    end
    
endmodule