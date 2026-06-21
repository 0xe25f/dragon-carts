; =====================================================================
;  BRICK BREAKER for the Dragon Palm - INFINITE EDITION
;
;  Controls:
;    Left / Right  - move paddle
;    U, K, Start   - restart after game over
;
;  Updates:
;    * Pixel-plotted "GAME OVER" screen overlay.
;    * Infinite procedural levels after Level 1.
;    * PRNG table implementation for unique layout generation.
; =====================================================================

PADDLE_Y    EQU 118
PADDLE_W    EQU 24
PADDLE_H    EQU 4
PADDLE_MIN  EQU 2
PADDLE_MAX  EQU 102
PADDLE_STEP EQU 1
PADDLE_TAIL EQU 23
BALL_SIZE   EQU 2
BALL_RATE   EQU 1
DLY_O       EQU 1
DLY_I       EQU 64

; =====================================================================
;  BOOT / INIT
; =====================================================================
start:
  JMP reset_full

reset_full:
  LD_A 3
  STA [lives]
  LD_A 1
  STA [level]
  LD_A 0
  STA [rng_seed]
  JMP reset_board

next_level:
  LD_A [level]
  LD_X 1
  ADD_A
  STA [level]
  JMP reset_board

reset_board:
  ; clear VRAM $2000..$3FFF
  LD_A $20
  STA [cs_st+2]
  LD_A 0
  STA [cs_st+1]
cs_loop:
  LD_A 0
cs_st: STA [$2000]
  LD_A [cs_st+1]
  LD_X 1
  ADD_A
  STA [cs_st+1]
  JNZ cs_loop
  LD_A [cs_st+2]
  LD_X 1
  ADD_A
  STA [cs_st+2]
  LD_X $40
  SUB_A
  JNZ cs_loop

  ; base game state
  LD_A 52
  STA [paddle_x]
  LD_A 64
  STA [ball_x]
  LD_A 86
  STA [ball_y]
  LD_A 1
  STA [ball_dx]
  LD_A $ff
  STA [ball_dy]
  LD_A 0
  STA [game_state]
  STA [ball_tick]

  ; top wall
  LD_A 0
  STA [rect_x]
  STA [rect_y]
  LD_A 128
  STA [rect_w]
  LD_A 1
  STA [rect_h]
  LD_A 6
  STA [rect_color]
  LD_A 1
  STA [rect_ret]
  JMP draw_rect
dr_site1:
  ; left wall
  LD_A 0
  STA [rect_x]
  STA [rect_y]
  LD_A 1
  STA [rect_w]
  LD_A 127
  STA [rect_h]
  LD_A 6
  STA [rect_color]
  LD_A 2
  STA [rect_ret]
  JMP draw_rect
dr_site2:
  ; right wall
  LD_A 127
  STA [rect_x]
  LD_A 0
  STA [rect_y]
  LD_A 1
  STA [rect_w]
  LD_A 127
  STA [rect_h]
  LD_A 6
  STA [rect_color]
  LD_A 3
  STA [rect_ret]
  JMP draw_rect
dr_site3:
  ; Route to correct builder based on level
  LD_A [level]
  LD_X 1
  SUB_A
  JNZ jmp_gen_bricks
  JMP init_bricks

jmp_gen_bricks:
  JMP gen_bricks

; =====================================================================
;  LEVEL 1 BUILDER (Classic)
; =====================================================================
init_bricks:
  LD_A 40
  STA [remaining]
  LD_A 0
  STA [ib_row]
  STA [ib_col]
  STA [ib_idx]

ib_loop:
  LD_A [ib_row]
  STA [ib_crd+1]
ib_crd: LD_A [row_to_color]
  STA [rect_color]

  LD_A [ib_idx]
  STA [ib_wr+1]
  LD_A [rect_color]
ib_wr: STA [bricks]

  LD_A [ib_col]
  STA [ib_xrd+1]
ib_xrd: LD_A [col_to_x]
  STA [rect_x]

  LD_A [ib_row]
  STA [ib_yrd+1]
ib_yrd: LD_A [row_to_y]
  STA [rect_y]

  LD_A 12
  STA [rect_w]
  LD_A 5
  STA [rect_h]
  LD_A 4
  STA [rect_ret]
  JMP draw_rect
dr_site4:
  LD_A [ib_idx]
  LD_X 1
  ADD_A
  STA [ib_idx]
  LD_A [ib_col]
  LD_X 1
  ADD_A
  STA [ib_col]
  LD_X 8
  SUB_A
  JNZ ib_loop

  LD_A 0
  STA [ib_col]
  LD_A [ib_row]
  LD_X 1
  ADD_A
  STA [ib_row]
  LD_X 5
  SUB_A
  JNZ ib_loop
  JMP init_entities

; =====================================================================
;  PROCEDURAL LEVEL BUILDER (Level 2+)
; =====================================================================
gen_bricks:
  LD_A 0
  STA [ib_row]
  STA [ib_col]
  STA [ib_idx]
  STA [remaining]

  ; Advance PRNG seed
  LD_A [rng_seed]
  LD_X 37
  ADD_A
  STA [rng_seed]
  STA [gb_rdd+1]

gb_loop:
  ; Read random color
gb_rdd: LD_A [$1500]
  STA [rect_color]

  ; Increment PRNG pointer
  LD_A [gb_rdd+1]
  LD_X 1
  ADD_A
  STA [gb_rdd+1]

  ; Store to game logic array
  LD_A [ib_idx]
  STA [gb_wr+1]
  LD_A [rect_color]
gb_wr: STA [bricks]

  ; If color is 0, skip drawing (leaves a gap)
  JNZ gb_draw_brick
  JMP gb_next

gb_draw_brick:
  ; Track how many solid bricks exist this level
  LD_A [remaining]
  LD_X 1
  ADD_A
  STA [remaining]

  LD_A [ib_col]
  STA [gb_xrd+1]
gb_xrd: LD_A [col_to_x]
  STA [rect_x]

  LD_A [ib_row]
  STA [gb_yrd+1]
gb_yrd: LD_A [row_to_y]
  STA [rect_y]

  LD_A 12
  STA [rect_w]
  LD_A 5
  STA [rect_h]
  LD_A 15
  STA [rect_ret]
  JMP draw_rect

dr_site15:
gb_next:
  LD_A [ib_idx]
  LD_X 1
  ADD_A
  STA [ib_idx]
  LD_A [ib_col]
  LD_X 1
  ADD_A
  STA [ib_col]
  LD_X 8
  SUB_A
  JNZ gb_loop

  LD_A 0
  STA [ib_col]
  LD_A [ib_row]
  LD_X 1
  ADD_A
  STA [ib_row]
  LD_X 5
  SUB_A
  JNZ gb_loop

  ; Failsafe: if RNG generated a completely empty board, force 1 brick
  LD_A [remaining]
  JNZ gb_done
  LD_A 1
  STA [remaining]
  LD_A 14
  STA [bricks]
  LD_A 8
  STA [rect_x]
  LD_A 16
  STA [rect_y]
  LD_A 12
  STA [rect_w]
  LD_A 5
  STA [rect_h]
  LD_A 14
  STA [rect_color]
  LD_A 16
  STA [rect_ret]
  JMP draw_rect
dr_site16:

gb_done:
  JMP init_entities

; =====================================================================
;  DRAW ENTITIES & START LOOP
; =====================================================================
init_entities:
  ; initial paddle (full draw)
  LD_A [paddle_x]
  STA [rect_x]
  LD_A PADDLE_Y
  STA [rect_y]
  LD_A PADDLE_W
  STA [rect_w]
  LD_A PADDLE_H
  STA [rect_h]
  LD_A 15
  STA [rect_color]
  LD_A 5
  STA [rect_ret]
  JMP draw_rect
dr_site5:
  ; initial ball
  LD_A [ball_x]
  STA [rect_x]
  LD_A [ball_y]
  STA [rect_y]
  LD_A BALL_SIZE
  STA [rect_w]
  STA [rect_h]
  LD_A 15
  STA [rect_color]
  LD_A 12
  STA [rect_ret]
  JMP draw_rect

; =====================================================================
;  MAIN LOOP
; =====================================================================
main_loop:
  LD_A [game_state]
  JNZ wait_restart

  RDIN
  STA [in_cur]

  ; exact Left input
  LD_A [in_cur]
  LD_X 4
  SUB_A
  JNZ chk_right
  LD_A [paddle_x]
  LD_X PADDLE_MIN
  SUB_A
  JNZ move_left
  JMP input_done

move_left:
  ; Delta render: Erase rightmost column of old paddle
  LD_A [paddle_x]
  LD_X PADDLE_TAIL
  ADD_A
  STA [rect_x]
  LD_A PADDLE_Y
  STA [rect_y]
  LD_A PADDLE_STEP
  STA [rect_w]
  LD_A PADDLE_H
  STA [rect_h]
  LD_A 0
  STA [rect_color]
  LD_A 7
  STA [rect_ret]
  JMP draw_rect
dr_site7:
  ; Move paddle left and draw new leftmost column
  LD_A [paddle_x]
  LD_X PADDLE_STEP
  SUB_A
  STA [paddle_x]
  STA [rect_x]
  LD_A PADDLE_Y
  STA [rect_y]
  LD_A PADDLE_STEP
  STA [rect_w]
  LD_A PADDLE_H
  STA [rect_h]
  LD_A 15
  STA [rect_color]
  LD_A 8
  STA [rect_ret]
  JMP draw_rect
dr_site8:
  JMP input_done

chk_right:
  LD_A [in_cur]
  LD_X 8
  SUB_A
  JNZ input_done
  LD_A [paddle_x]
  LD_X PADDLE_MAX
  SUB_A
  JNZ move_right
  JMP input_done

move_right:
  ; Delta render: Erase leftmost column of old paddle
  LD_A [paddle_x]
  STA [rect_x]
  LD_A PADDLE_Y
  STA [rect_y]
  LD_A PADDLE_STEP
  STA [rect_w]
  LD_A PADDLE_H
  STA [rect_h]
  LD_A 0
  STA [rect_color]
  LD_A 9
  STA [rect_ret]
  JMP draw_rect
dr_site9:
  ; Move paddle right and draw new rightmost column
  LD_A [paddle_x]
  LD_X PADDLE_STEP
  ADD_A
  STA [paddle_x]
  LD_X PADDLE_TAIL
  ADD_A
  STA [rect_x]
  LD_A PADDLE_Y
  STA [rect_y]
  LD_A PADDLE_STEP
  STA [rect_w]
  LD_A PADDLE_H
  STA [rect_h]
  LD_A 15
  STA [rect_color]
  LD_A 10
  STA [rect_ret]
  JMP draw_rect
dr_site10:
  JMP input_done

input_done:
  LD_A [ball_tick]
  LD_X 1
  ADD_A
  STA [ball_tick]
  LD_X BALL_RATE
  SUB_A
  JNZ frame_delay
  LD_A 0
  STA [ball_tick]

  ; erase old ball before physics
  LD_A [ball_x]
  STA [rect_x]
  LD_A [ball_y]
  STA [rect_y]
  LD_A BALL_SIZE
  STA [rect_w]
  STA [rect_h]
  LD_A 0
  STA [rect_color]
  LD_A 11
  STA [rect_ret]
  JMP draw_rect

dr_site11:
  JMP update_ball

; =====================================================================
;  BALL PHYSICS
; =====================================================================
update_ball:
  ; left wall
  LD_A [ball_dx]
  LD_X $ff
  SUB_A
  JNZ chk_wall_right
  LD_A [ball_x]
  LD_X 1
  SUB_A
  JNZ chk_wall_right
  LD_A 1
  STA [ball_dx]

chk_wall_right:
  ; right wall
  LD_A [ball_dx]
  LD_X 1
  SUB_A
  JNZ chk_top_wall
  LD_A [ball_x]
  LD_X 125
  SUB_A
  JNZ chk_top_wall
  LD_A $ff
  STA [ball_dx]

chk_top_wall:
  ; top wall
  LD_A [ball_dy]
  LD_X $ff
  SUB_A
  JNZ chk_paddle
  LD_A [ball_y]
  LD_X 1
  SUB_A
  JNZ chk_paddle
  LD_A 1
  STA [ball_dy]

chk_paddle:
  ; paddle hit
  LD_A [ball_dy]
  LD_X 1
  SUB_A
  JNZ chk_miss
  LD_A [ball_y]
  LD_X 116
  SUB_A
  JNZ chk_miss
  LD_A [paddle_x]
  STA [pd_x+1]
pd_x: LD_X 0
  LD_A [ball_x]
  SUB_A
  STA [pd_rd+1]
pd_rd: LD_A [paddle_delta]
  STA [hit_code]
  JNZ paddle_hit
  JMP chk_miss

paddle_hit:
  LD_A $ff
  STA [ball_dy]
  LD_A [hit_code]
  LD_X 1
  SUB_A
  JNZ paddle_hit_right
  LD_A $ff
  STA [ball_dx]
  JMP chk_miss
paddle_hit_right:
  LD_A 1
  STA [ball_dx]

chk_miss:
  ; miss / lose life
  LD_A [ball_dy]
  LD_X 1
  SUB_A
  JNZ compute_next
  LD_A [ball_y]
  LD_X 124
  SUB_A
  JNZ compute_next
  JMP miss_ball

compute_next:
  LD_A [ball_dx]
  STA [cn_dx+1]
cn_dx: LD_X 0
  LD_A [ball_x]
  ADD_A
  STA [next_x]
  LD_A [ball_dy]
  STA [cn_dy+1]
cn_dy: LD_X 0
  LD_A [ball_y]
  ADD_A
  STA [next_y]
  JMP check_brick

check_brick:
  ; row mapping
  LD_A [next_y]
  STA [br_yrd+1]
br_yrd: LD_A [y_to_row]
  STA [hit_row]
  LD_X $ff
  SUB_A
  JNZ brick_has_row
  JMP move_ball

brick_has_row:
  ; col mapping
  LD_A [next_x]
  STA [br_xrd+1]
br_xrd: LD_A [x_to_col]
  STA [hit_col]
  LD_X $ff
  SUB_A
  JNZ brick_has_col
  JMP move_ball

brick_has_col:
  ; index mapping
  LD_A [hit_row]
  STA [br_offrd+1]
br_offrd: LD_A [row_offsets]
  STA [hit_idx]
  LD_A [hit_col]
  STA [br_colx+1]
br_colx: LD_X 0
  LD_A [hit_idx]
  ADD_A
  STA [hit_idx]

  ; read brick array
  LD_A [hit_idx]
  STA [br_stread+1]
br_stread: LD_A [bricks]
  STA [hit_color]
  JNZ brick_hit
  JMP move_ball

brick_hit:
  ; remove brick
  LD_A [hit_idx]
  STA [br_stwrite+1]
  LD_A 0
br_stwrite: STA [bricks]

  ; erase visually
  LD_A [hit_col]
  STA [br_exrd+1]
br_exrd: LD_A [col_to_x]
  STA [rect_x]
  LD_A [hit_row]
  STA [br_eyrd+1]
br_eyrd: LD_A [row_to_y]
  STA [rect_y]
  LD_A 12
  STA [rect_w]
  LD_A 5
  STA [rect_h]
  LD_A 0
  STA [rect_color]
  LD_A 13
  STA [rect_ret]
  JMP draw_rect

dr_site13:
  ; Level beaten check
  LD_A [remaining]
  LD_X 1
  SUB_A
  STA [remaining]
  JNZ brick_bounce
  JMP next_level

brick_bounce:
  LD_A [ball_dy]
  LD_X 1
  SUB_A
  JNZ brick_set_down
  LD_A $ff
  STA [ball_dy]
  JMP brick_recompute_y
brick_set_down:
  LD_A 1
  STA [ball_dy]

brick_recompute_y:
  LD_A [ball_dy]
  STA [bry_dy+1]
bry_dy: LD_X 0
  LD_A [ball_y]
  ADD_A
  STA [next_y]
  JMP move_ball

move_ball:
  LD_A [next_x]
  STA [ball_x]
  LD_A [next_y]
  STA [ball_y]
  LD_A [ball_x]
  STA [rect_x]
  LD_A [ball_y]
  STA [rect_y]
  LD_A BALL_SIZE
  STA [rect_w]
  STA [rect_h]
  LD_A 15
  STA [rect_color]
  LD_A 12
  STA [rect_ret]
  JMP draw_rect

dr_site12:
  JMP frame_delay

; =====================================================================
;  LIFE / GAME OVER HANDLERS
; =====================================================================
miss_ball:
  LD_A [lives]
  LD_X 1
  SUB_A
  STA [lives]
  JNZ serve_ball
  LD_A 1
  STA [game_state]
  JMP game_over

serve_ball:
  LD_A 64
  STA [ball_x]
  LD_A 86
  STA [ball_y]
  LD_A 1
  STA [ball_dx]
  LD_A $ff
  STA [ball_dy]
  LD_A [ball_x]
  STA [rect_x]
  LD_A [ball_y]
  STA [rect_y]
  LD_A BALL_SIZE
  STA [rect_w]
  STA [rect_h]
  LD_A 15
  STA [rect_color]
  LD_A 12
  STA [rect_ret]
  JMP draw_rect

game_over:
  LD_A 0
  STA [go_ptr]
go_loop:
  ; Read X Coordinate
  LD_A [go_ptr]
  STA [go_rd1+1]
go_rd1: LD_A [$1400]
  ; If X == 255, we hit the end of the pixel array
  LD_X 255
  SUB_A
  JNZ go_cont
  JMP wait_restart
go_cont:
  ; Recover X (since SUB_A consumed it)
  LD_A [go_rd1+1]
  STA [go_rdx+1]
go_rdx: LD_A [$1400]
  STA [go_px_x+1]
  ; Read Y Coordinate
  LD_A [go_ptr]
  LD_X 1
  ADD_A
  STA [go_rdy+1]
go_rdy: LD_A [$1400]
  STA [go_px_y+1]
  ; Plot Pixel
  LD_A 8
go_px_x: LD_X 0
go_px_y: LD_Y 0
  DRW
  ; Advance Pointer by 2
  LD_A [go_ptr]
  LD_X 2
  ADD_A
  STA [go_ptr]
  JMP go_loop

wait_restart:
  RDIN
  STA [temp_in]
  LD_X 16     ; U button
  SUB_A
  JNZ chk_k
  JMP reset_full
chk_k:
  LD_A [temp_in]
  LD_X 32     ; K button
  SUB_A
  JNZ chk_st
  JMP reset_full
chk_st:
  LD_A [temp_in]
  LD_X 64     ; START button
  SUB_A
  JNZ restart_delay
  JMP reset_full
restart_delay:
  JMP frame_delay

; =====================================================================
;  FRAME DELAY
; =====================================================================
frame_delay:
  LD_A DLY_O
  STA [d_o]
d_ol:
  LD_A DLY_I     
  STA [d_i]
d_il:
  LD_A [d_i]
  LD_X 1
  SUB_A
  STA [d_i]
  JNZ d_il
  LD_A [d_o]
  LD_X 1
  SUB_A
  STA [d_o]
  JNZ d_ol
  JMP main_loop

; =====================================================================
;  DRAW_RECT (Generic Rectangle Block Drawer)
; =====================================================================
draw_rect:
  LD_A [rect_y]
  STA [dr_yld+1]
  LD_A [rect_h]
  STA [dr_hcnt]
dr_row:
  LD_A [rect_x]
  STA [dr_xld+1]
  LD_A [rect_w]
  STA [dr_wcnt]
dr_col:
  LD_A [rect_color]
dr_xld: LD_X 0
dr_yld: LD_Y 0
  DRW
  LD_A [dr_xld+1]
  LD_X 1
  ADD_A
  STA [dr_xld+1]
  LD_A [dr_wcnt]
  LD_X 1
  SUB_A
  STA [dr_wcnt]
  JNZ dr_col
  LD_A [dr_yld+1]
  LD_X 1
  ADD_A
  STA [dr_yld+1]
  LD_A [dr_hcnt]
  LD_X 1
  SUB_A
  STA [dr_hcnt]
  JNZ dr_row

  LD_A [rect_ret]
  LD_X 1
  SUB_A
  JNZ dr_ret2
  JMP dr_site1
dr_ret2:
  LD_A [rect_ret]
  LD_X 2
  SUB_A
  JNZ dr_ret3
  JMP dr_site2
dr_ret3:
  LD_A [rect_ret]
  LD_X 3
  SUB_A
  JNZ dr_ret4
  JMP dr_site3
dr_ret4:
  LD_A [rect_ret]
  LD_X 4
  SUB_A
  JNZ dr_ret5
  JMP dr_site4
dr_ret5:
  LD_A [rect_ret]
  LD_X 5
  SUB_A
  JNZ dr_ret7
  JMP dr_site5
dr_ret7:
  LD_A [rect_ret]
  LD_X 7
  SUB_A
  JNZ dr_ret8
  JMP dr_site7
dr_ret8:
  LD_A [rect_ret]
  LD_X 8
  SUB_A
  JNZ dr_ret9
  JMP dr_site8
dr_ret9:
  LD_A [rect_ret]
  LD_X 9
  SUB_A
  JNZ dr_ret10
  JMP dr_site9
dr_ret10:
  LD_A [rect_ret]
  LD_X 10
  SUB_A
  JNZ dr_ret11
  JMP dr_site10
dr_ret11:
  LD_A [rect_ret]
  LD_X 11
  SUB_A
  JNZ dr_ret12
  JMP dr_site11
dr_ret12:
  LD_A [rect_ret]
  LD_X 12
  SUB_A
  JNZ dr_ret13
  JMP dr_site12
dr_ret13:
  LD_A [rect_ret]
  LD_X 13
  SUB_A
  JNZ dr_ret15
  JMP dr_site13
dr_ret15:
  LD_A [rect_ret]
  LD_X 15
  SUB_A
  JNZ dr_ret16
  JMP dr_site15
dr_ret16:
  JMP dr_site16

; =====================================================================
;  LOOKUP TABLES
; =====================================================================
ORG $1400
game_over_pixels:
  DB 46,61, 47,61, 48,61, 46,62, 46,63, 48,63, 46,64, 48,64
  DB 46,65, 47,65, 48,65, 51,61, 50,62, 52,62, 50,63, 51,63
  DB 52,63, 50,64, 52,64, 50,65, 52,65, 54,61, 56,61, 54,62
  DB 55,62, 56,62, 54,63, 56,63, 54,64, 56,64, 54,65, 56,65
  DB 58,61, 59,61, 60,61, 58,62, 58,63, 59,63, 60,63, 58,64
  DB 58,65, 59,65, 60,65, 67,61, 68,61, 69,61, 67,62, 69,62
  DB 67,63, 69,63, 67,64, 69,64, 67,65, 68,65, 69,65, 71,61
  DB 73,61, 71,62, 73,62, 71,63, 73,63, 71,64, 73,64, 72,65
  DB 75,61, 76,61, 77,61, 75,62, 75,63, 76,63, 77,63, 75,64
  DB 75,65, 76,65, 77,65, 79,61, 80,61, 79,62, 81,62, 79,63
  DB 80,63, 79,64, 81,64, 79,65, 81,65, 255,255

ORG $1500
rng_table:
  DB 12,0,14,5,10,0,13,2,8,0,1,11,15,0,3,9
  DB 0,11,4,13,0,12,6,15,0,2,14,7,0,9,1,10
  DB 14,3,0,8,12,0,5,11,15,0,10,2,0,13,6,1
  DB 7,0,15,4,9,0,11,14,0,3,1,12,0,8,5,10
  DB 0,10,6,15,0,12,2,8,0,14,9,1,0,13,4,11
  DB 15,0,3,14,10,0,5,1,12,0,8,11,0,9,2,6
  DB 0,12,1,9,0,14,10,4,0,15,3,11,0,6,8,5
  DB 11,0,14,2,7,0,13,10,0,1,9,15,0,4,12,3
  DB 0,8,5,1,0,12,15,9,0,11,2,14,0,10,6,13
  DB 14,0,9,4,15,0,8,1,0,12,5,11,0,3,10,2
  DB 0,1,12,6,0,15,9,14,0,4,11,3,0,10,8,5
  DB 10,0,15,2,11,0,6,12,0,1,14,9,0,13,4,8
  DB 0,14,3,10,0,8,11,1,0,15,5,12,0,9,2,6
  DB 13,0,6,15,9,0,12,4,0,14,10,1,0,11,8,3
  DB 0,9,11,2,0,14,5,10,0,15,1,8,0,12,6,4
  DB 15,0,8,14,1,0,10,3,0,12,9,11,0,5,13,2

ORG $1600
x_to_col:
  DB 255,255,255,255,255,255,255,255,0,0,0,0,0,0,0,0
  DB 0,0,0,0,0,0,1,1,1,1,1,1,1,1,1,1
  DB 1,1,1,1,2,2,2,2,2,2,2,2,2,2,2,2
  DB 2,2,3,3,3,3,3,3,3,3,3,3,3,3,3,3
  DB 4,4,4,4,4,4,4,4,4,4,4,4,4,4,5,5
  DB 5,5,5,5,5,5,5,5,5,5,5,5,6,6,6,6
  DB 6,6,6,6,6,6,6,6,6,6,7,7,7,7,7,7
  DB 7,7,7,7,7,7,7,7,255,255,255,255,255,255,255,255

ORG $1700
y_to_row:
  DB 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
  DB 0,0,0,0,0,0,0,1,1,1,1,1,1,1,2,2
  DB 2,2,2,2,2,3,3,3,3,3,3,3,4,4,4,4
  DB 4,4,4,255,255,255,255,255,255,255,255,255,255,255,255,255
  DB 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
  DB 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
  DB 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
  DB 255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255

ORG $1800
paddle_delta:
  DB 1,1,1,1,1,1,1,1,1,1,1,1,2,2,2,2
  DB 2,2,2,2,2,2,2,2,0,0,0,0,0,0,0,0
  DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
  DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1

ORG $1900
row_offsets:
  DB 0,8,16,24,32

ORG $1A00
bricks:
  DB 0,0,0,0,0,0,0,0
  DB 0,0,0,0,0,0,0,0
  DB 0,0,0,0,0,0,0,0
  DB 0,0,0,0,0,0,0,0
  DB 0,0,0,0,0,0,0,0

ORG $1B00
col_to_x:
  DB 8,22,36,50,64,78,92,106

ORG $1C00
row_to_y:
  DB 16,23,30,37,44

ORG $1D00
row_to_color:
  DB 12,10,14,11,13

; =====================================================================
;  VARIABLES
; =====================================================================
ORG $1E00
paddle_x:   DB 0
ball_x:     DB 0
ball_y:     DB 0
ball_dx:    DB 0
ball_dy:    DB 0
next_x:     DB 0
next_y:     DB 0
lives:      DB 0
remaining:  DB 0
game_state: DB 0
ball_tick:  DB 0
in_cur:     DB 0
hit_code:   DB 0
hit_row:    DB 0
hit_col:    DB 0
hit_idx:    DB 0
hit_color:  DB 0
level:      DB 0
rng_seed:   DB 0

rect_x:     DB 0
rect_y:     DB 0
rect_w:     DB 0
rect_h:     DB 0
rect_color: DB 0
rect_ret:   DB 0
dr_wcnt:    DB 0
dr_hcnt:    DB 0

ib_row:     DB 0
ib_col:     DB 0
ib_idx:     DB 0
d_o:        DB 0
d_i:        DB 0
go_ptr:     DB 0
temp_in:    DB 0
; === END OF FILE ===