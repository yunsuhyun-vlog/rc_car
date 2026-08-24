`timescale 1ns / 1ps

module encoder_counter (
    input clk,
    input rst,
    input enc_pin,            // 엔코더 센서 핀
    input dir,                // 모터 회전 방향 (1: 전진, 0: 후진)
    output reg signed [15:0] count // 16-bit Signed 누적 카운트 (-32768 ~ +32767)
);
    // 1. 비동기 신호 동기화용 레지스터
    reg enc_sync_1, enc_sync_2;
    
    // 2. 디바운스(노이즈 필터)용 레지스터 및 타이머
    reg [16:0] debounce_cnt;
    localparam DEBOUNCE_MAX = 17'd100_000; // 100MHz 기준 1ms 대기 (노이즈 완벽 차단)
    
    reg enc_debounced; // 깔끔하게 걸러진 최종 신호
    reg enc_prev;      // 엣지 검출용 이전 상태
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            enc_sync_1 <= 1'b0;
            enc_sync_2 <= 1'b0;
            debounce_cnt <= 17'd0;
            enc_debounced <= 1'b0;
            enc_prev <= 1'b0;
            count <= 16'd0;
        end else begin
            // 1단계: 외부 비동기 신호를 클럭에 동기화
            enc_sync_1 <= enc_pin;
            enc_sync_2 <= enc_sync_1;
            
            // 2단계: 디바운싱 (신호가 1ms 동안 안정적으로 유지될 때만 상태 변경)
            if (enc_sync_2 == enc_debounced) begin
                debounce_cnt <= 17'd0; // 상태가 같으면 카운터 초기화
            end else begin
                debounce_cnt <= debounce_cnt + 1;
                if (debounce_cnt >= DEBOUNCE_MAX) begin
                    enc_debounced <= enc_sync_2; // 1ms 동안 유지되었으므로 상태 업데이트
                    debounce_cnt <= 17'd0;
                end
            end
            
            // 3단계: 엣지 검출 및 카운트 (걸러진 신호 기준)
            enc_prev <= enc_debounced;
            
            // Falling Edge 검출 (1 -> 0으로 떨어지는 순간)
            if (enc_prev == 1'b1 && enc_debounced == 1'b0) begin
                if (dir == 1'b1)
                    count <= count + 1; // 전진 시 카운트 증가
                else
                    count <= count - 1; // 후진 시 카운트 감소
            end
        end
    end
endmodule

