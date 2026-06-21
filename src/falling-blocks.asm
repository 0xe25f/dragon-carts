; =====================================================================
;  Falling Blocks for the Dragon Palm
;  10x20 playfield, 7 tetrominoes, rotation, soft/hard drop, line clear.
;
;  Controls:  Left/Right = move,  U = rotate,  Down = soft drop,
;             Up = hard drop,  Start = restart after game over.
;
;  The CPU has no CALL/RET and no AND/shift, so:
;   * "subroutines" return through a small id-dispatch (xx_ret variable).
;   * board cell access uses self-modifying address low bytes
;     (all tables are page-aligned so the high byte is constant).
;   * bounds are checked with col_ok / row_ok lookup tables instead of
;     signed comparisons.
;   * columns carry a +64 bias so a piece at the left wall never wraps
;     a byte from 0 to 255.
; =====================================================================

ORIGINX EQU 4          ; playfield top-left pixel
ORIGINY EQU 4
COLBIAS EQU 64         ; column bias (real col 0..9 -> stored 64..73)
; The reference runner executes ~500 CPU instructions per displayed frame
; (~30000/sec) and repaints the whole screen from VRAM every frame.  So the
; game is paced by a short busy-delay; GRAV counts game loops per gravity step.
GRAV    EQU 16         ; game loops between gravity steps (~0.8s fall)
DLY_O   EQU 1          ; outer delay count (raise to slow the game down)

; ---- right-hand sidebar layout ----
; Playfield occupies x=4..63.  A 2px separator bar sits at x=65..66, and the
; preview box + score are centred in the region between the bar and x=127
; (centre ~= 97).
BARX    EQU 65         ; separator bar, left pixel (2px wide)
BARCOL  EQU 6          ; separator bar colour
PVX     EQU 85         ; next-piece preview box, top-left pixel (24px -> centre 97)
PVY     EQU 14
BOXBG   EQU 5          ; preview box background colour
SCX     EQU 78         ; score digits, top-left pixel (centred ~97)
SCY     EQU 96

; =====================================================================
;  TITLE SCREEN  (execution starts here at $0000)
; =====================================================================
title_screen:
  ; clear the screen (VRAM $2000..$3FFF)
  LD_A $20
  STA [ts_st+2]
  LD_A 0
  STA [ts_st+1]
ts_loop:
  LD_A 0
ts_st: STA [$2000]
  LD_A [ts_st+1]
  LD_X 1
  ADD_A
  STA [ts_st+1]
  JNZ ts_loop
  LD_A [ts_st+2]
  LD_X 1
  ADD_A
  STA [ts_st+2]
  LD_X $40
  SUB_A
  JNZ ts_loop

  ; title text uses the letter font / strings in page $1F
  LD_A $1F
  STA [str_page]
  ; "FALLING" (scale 3) centred near the top
  LD_A str_falling
  STA [strptr]
  LD_A 19
  STA [str_x]
  LD_A 26
  STA [str_y]
  LD_A 3
  STA [str_sc]
  LD_A 10
  STA [str_col]
  LD_A 1
  STA [str_ret]
  JMP draw_string
ds_s1:
  ; "BLOCKS" (scale 3)
  LD_A str_blocks
  STA [strptr]
  LD_A 19
  STA [str_x]
  LD_A 50
  STA [str_y]
  LD_A 3
  STA [str_sc]
  LD_A 12
  STA [str_col]
  LD_A 2
  STA [str_ret]
  JMP draw_string
ds_s2:
  ; "PRESS START" prompt (scale 2)
  LD_A str_press
  STA [strptr]
  LD_A 9
  STA [str_x]
  LD_A 96
  STA [str_y]
  LD_A 2
  STA [str_sc]
  LD_A 15
  STA [str_col]
  LD_A 3
  STA [str_ret]
  JMP draw_string
ds_s3:
  ; wait until Start is pressed, then begin the game
title_wait:
  RDIN
  LD_X 64
  SUB_A
  JNZ title_wait
  JMP init

; =====================================================================
;  INIT  (game start; also the restart target)
; =====================================================================
init:
  ; clear the 200-cell board
  LD_A 0
  STA [ib_i]
ib_loop:
  LD_A [ib_i]
  STA [ib_st+1]
  LD_A 0
ib_st: STA [board]
  LD_A [ib_i]
  LD_X 1
  ADD_A
  STA [ib_i]
  LD_X 200
  SUB_A
  JNZ ib_loop

  ; reset game state
  LD_A 0
  STA [gameover]
  STA [go_drawn]
  STA [grav_cnt]
  STA [in_prev]
  STA [bagidx]

  ; reset score (BCD digits) and next piece
  LD_A 0
  STA [sc_th]
  STA [sc_hu]
  STA [sc_te]
  STA [sc_on]
  STA [next_piece]

  ; clear the screen (VRAM $2000..$3FFF)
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
  JNZ cs_loop          ; low byte not wrapped -> keep going in this page
  LD_A [cs_st+2]
  LD_X 1
  ADD_A
  STA [cs_st+2]
  LD_X $40
  SUB_A
  JNZ cs_loop          ; high byte != $40 -> continue

  ; board is empty and the screen is already black -> no board redraw needed
  ; draw the separator bar
  JMP draw_bar
bar_ret:
  ; draw the initial score (0000)
  LD_A 1
  STA [sc_ret]
  JMP draw_score
sc_s1:
  ; spawn first piece (this also draws the next-piece preview)
  LD_A 1
  STA [sp_ret]
  JMP spawn
sp_site1:
  JMP present_new

; =====================================================================
;  MAIN LOOP
; =====================================================================
main_loop:
  LD_A [gameover]
  JNZ go_handle

  ; ---- read input ----
  RDIN
  STA [in_cur]

  ; advance pseudo-random bag every frame (0..6)
  LD_A [bagidx]
  LD_X 1
  ADD_A
  STA [bagidx]
  LD_X 7
  SUB_A
  JNZ bag_ok
  LD_A 0
  STA [bagidx]
bag_ok:

  ; ---- ROTATE : Up (1), edge triggered ----
  LD_A [in_cur]
  LD_X 1
  SUB_A
  JNZ chk_left
  LD_A [in_prev]
  LD_X 1
  SUB_A
  JNZ do_rotate
  JMP input_done
do_rotate:
  LD_A [cur_rot]
  LD_X 1
  ADD_A
  STA [try_rot]
  LD_X 4
  SUB_A
  JNZ rot_keep
  LD_A 0
  STA [try_rot]
rot_keep:
  LD_A [cur_col]
  STA [try_col]
  LD_A [cur_row]
  STA [try_row]
  LD_A 3
  STA [coll_ret]
  JMP collides
co_s3:
  LD_A [coll]
  JNZ input_done
  LD_A [try_rot]
  STA [cur_rot]
  JMP input_done

  ; ---- LEFT : 4, edge triggered ----
chk_left:
  LD_A [in_cur]
  LD_X 4
  SUB_A
  JNZ chk_right
  LD_A [in_prev]
  LD_X 4
  SUB_A
  JNZ do_left
  JMP input_done
do_left:
  LD_A [cur_col]
  LD_X 1
  SUB_A
  STA [try_col]
  LD_A [cur_row]
  STA [try_row]
  LD_A [cur_rot]
  STA [try_rot]
  LD_A 1
  STA [coll_ret]
  JMP collides
co_s1:
  LD_A [coll]
  JNZ input_done
  LD_A [try_col]
  STA [cur_col]
  JMP input_done

  ; ---- RIGHT : 8, edge triggered ----
chk_right:
  LD_A [in_cur]
  LD_X 8
  SUB_A
  JNZ chk_up
  LD_A [in_prev]
  LD_X 8
  SUB_A
  JNZ do_right
  JMP input_done
do_right:
  LD_A [cur_col]
  LD_X 1
  ADD_A
  STA [try_col]
  LD_A [cur_row]
  STA [try_row]
  LD_A [cur_rot]
  STA [try_rot]
  LD_A 2
  STA [coll_ret]
  JMP collides
co_s2:
  LD_A [coll]
  JNZ input_done
  LD_A [try_col]
  STA [cur_col]
  JMP input_done

  ; ---- HARD DROP : U (16), edge triggered ----
chk_up:
  LD_A [in_cur]
  LD_X 16
  SUB_A
  JNZ chk_down
  LD_A [in_prev]
  LD_X 16
  SUB_A
  JNZ do_hard
  JMP input_done
do_hard:
  LD_A [cur_col]
  STA [try_col]
  LD_A [cur_rot]
  STA [try_rot]
hard_loop:
  LD_A [cur_row]
  LD_X 1
  ADD_A
  STA [try_row]
  LD_A 4
  STA [coll_ret]
  JMP collides
co_s4:
  LD_A [coll]
  JNZ do_lock
  LD_A [try_row]
  STA [cur_row]
  JMP hard_loop

  ; ---- SOFT DROP : Down (2), continuous ----
chk_down:
  LD_A [in_cur]
  LD_X 2
  SUB_A
  JNZ input_done
  LD_A [cur_col]
  STA [try_col]
  LD_A [cur_row]
  LD_X 1
  ADD_A
  STA [try_row]
  LD_A [cur_rot]
  STA [try_rot]
  LD_A 5
  STA [coll_ret]
  JMP collides
co_s5:
  LD_A [coll]
  JNZ input_done
  LD_A [try_row]
  STA [cur_row]
  LD_A 0
  STA [grav_cnt]
  JMP input_done

input_done:
  ; ---- gravity ----
  LD_A [grav_cnt]
  LD_X 1
  ADD_A
  STA [grav_cnt]
  LD_X GRAV
  SUB_A
  JNZ grav_skip
  LD_A 0
  STA [grav_cnt]
  LD_A [cur_col]
  STA [try_col]
  LD_A [cur_row]
  LD_X 1
  ADD_A
  STA [try_row]
  LD_A [cur_rot]
  STA [try_rot]
  LD_A 6
  STA [coll_ret]
  JMP collides
co_s6:
  LD_A [coll]
  JNZ do_lock
  LD_A [try_row]
  STA [cur_row]

grav_skip:
  ; ---- refresh the piece only if it actually moved this frame ----
  ; (redrawing every frame makes a stationary piece flicker)
  LD_A [drawn_col]
  STA [rfx+1]
rfx: LD_X 0
  LD_A [cur_col]
  SUB_A
  JNZ do_refresh
  LD_A [drawn_row]
  STA [rfy+1]
rfy: LD_X 0
  LD_A [cur_row]
  SUB_A
  JNZ do_refresh
  LD_A [drawn_rot]
  STA [rfr+1]
rfr: LD_X 0
  LD_A [cur_rot]
  SUB_A
  JNZ do_refresh
  JMP finish_frame
do_refresh:
  LD_A 1
  STA [bm_ret]
  JMP blit_move
bm_s1:

finish_frame:
  ; remember input for edge detection
  LD_A [in_cur]
  STA [in_prev]

  ; ---- frame delay ----
  LD_A DLY_O
  STA [d_o]
d_ol:
  LD_A 0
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

; ---- draw a freshly spawned piece (no erase) and record its position ----
present_new:
  LD_A [cur_col]
  STA [dpc_col]
  LD_A [cur_row]
  STA [dpc_row]
  LD_A [cur_rot]
  STA [dpc_rot]
  LD_A [cur_piece]
  LD_X 9
  ADD_A
  STA [draw_color]
  LD_A 1
  STA [dp_mode]
  LD_A 4
  STA [dp_ret]
  JMP draw_piece
dp_site4:
  LD_A [cur_col]
  STA [drawn_col]
  LD_A [cur_row]
  STA [drawn_row]
  LD_A [cur_rot]
  STA [drawn_rot]
  JMP finish_frame

; =====================================================================
;  BLIT_MOVE : flicker-free move of the piece's drawing from drawn_* to
;  cur_*.  Draw the new cells (mode 2, also marks them), erase only the old
;  cells the new piece does not cover (mode 3), then clear the marks
;  (mode 4).  return: bm_ret (1 -> bm_s1, 2 -> bm_s2)
; =====================================================================
blit_move:
  ; Pass A: draw new piece + mark its cells (mode 2)
  LD_A [cur_col]
  STA [dpc_col]
  LD_A [cur_row]
  STA [dpc_row]
  LD_A [cur_rot]
  STA [dpc_rot]
  LD_A [cur_piece]
  LD_X 9
  ADD_A
  STA [draw_color]
  LD_A 2
  STA [dp_mode]
  LD_A 1
  STA [dp_ret]
  JMP draw_piece
dp_site1:
  ; Pass B: erase old cells whose mark is clear (mode 3)
  LD_A [drawn_col]
  STA [dpc_col]
  LD_A [drawn_row]
  STA [dpc_row]
  LD_A [drawn_rot]
  STA [dpc_rot]
  LD_A 0
  STA [draw_color]
  LD_A 3
  STA [dp_mode]
  LD_A 2
  STA [dp_ret]
  JMP draw_piece
dp_site2:
  ; Pass C: clear marks on the new cells (mode 4)
  LD_A [cur_col]
  STA [dpc_col]
  LD_A [cur_row]
  STA [dpc_row]
  LD_A [cur_rot]
  STA [dpc_rot]
  LD_A 4
  STA [dp_mode]
  LD_A 3
  STA [dp_ret]
  JMP draw_piece
dp_site3:
  ; record drawn position = cur
  LD_A [cur_col]
  STA [drawn_col]
  LD_A [cur_row]
  STA [drawn_row]
  LD_A [cur_rot]
  STA [drawn_rot]
  LD_A [bm_ret]
  LD_X 1
  SUB_A
  JNZ bm_dn1
  JMP bm_s1
bm_dn1:
  JMP bm_s2

; =====================================================================
;  LOCK PIECE  ->  clear lines  ->  (render only if a line cleared) -> spawn
; =====================================================================
do_lock:
  ; make sure the piece is drawn at its final resting position first
  ; (hard drops move cur_* without redrawing as they fall)
  LD_A 2
  STA [bm_ret]
  JMP blit_move
bm_s2:
  ; colour to write = cur_piece + 9
  LD_A [cur_piece]
  LD_X 9
  ADD_A
  STA [lk_color]
  ; poff = cur_piece*32 + cur_rot*8
  LD_A 0
  STA [lk_off]
  LD_A [cur_piece]
  STA [lk_mc]
lk_m32:
  LD_A [lk_mc]
  JNZ lk_m32b
  JMP lk_m32e
lk_m32b:
  LD_A [lk_off]
  LD_X 32
  ADD_A
  STA [lk_off]
  LD_A [lk_mc]
  LD_X 1
  SUB_A
  STA [lk_mc]
  JMP lk_m32
lk_m32e:
  LD_A [cur_rot]
  STA [lk_mc]
lk_m8:
  LD_A [lk_mc]
  JNZ lk_m8b
  JMP lk_m8e
lk_m8b:
  LD_A [lk_off]
  LD_X 8
  ADD_A
  STA [lk_off]
  LD_A [lk_mc]
  LD_X 1
  SUB_A
  STA [lk_mc]
  JMP lk_m8
lk_m8e:
  LD_A 4
  STA [lk_cells]
lk_cell:
  ; dx
  LD_A [lk_off]
  STA [lk_rd1+1]
lk_rd1: LD_A [piecedata]
  STA [lk_dx]
  LD_A [lk_off]
  LD_X 1
  ADD_A
  STA [lk_off]
  ; dy
  LD_A [lk_off]
  STA [lk_rd2+1]
lk_rd2: LD_A [piecedata]
  STA [lk_dy]
  LD_A [lk_off]
  LD_X 1
  ADD_A
  STA [lk_off]
  ; realc = cur_col + dx - COLBIAS
  LD_A [lk_dx]
  STA [lk_cx+1]
lk_cx: LD_X 0
  LD_A [cur_col]
  ADD_A
  LD_X COLBIAS
  SUB_A
  STA [lk_c]
  ; r = cur_row + dy
  LD_A [lk_dy]
  STA [lk_cy+1]
lk_cy: LD_X 0
  LD_A [cur_row]
  ADD_A
  STA [lk_r]
  ; idx = r*10 + realc
  LD_A 0
  STA [lk_idx]
  LD_A [lk_r]
  STA [lk_mc]
lk_r10:
  LD_A [lk_mc]
  JNZ lk_r10b
  JMP lk_r10e
lk_r10b:
  LD_A [lk_idx]
  LD_X 10
  ADD_A
  STA [lk_idx]
  LD_A [lk_mc]
  LD_X 1
  SUB_A
  STA [lk_mc]
  JMP lk_r10
lk_r10e:
  LD_A [lk_c]
  STA [lk_ax+1]
lk_ax: LD_X 0
  LD_A [lk_idx]
  ADD_A
  STA [lk_idx]
  ; board[idx] = colour
  LD_A [lk_idx]
  STA [lk_wr+1]
  LD_A [lk_color]
lk_wr: STA [board]
  ; next cell
  LD_A [lk_cells]
  LD_X 1
  SUB_A
  STA [lk_cells]
  JNZ lk_cell

  ; ---- clear full lines (compaction from the bottom) ----
  LD_A 0
  STA [cl_any]
  STA [cl_lines]
  LD_A 19
  STA [cl_wr]
  STA [cl_rd]
cl_loop:
  ; rdbase = rd*10
  LD_A 0
  STA [cl_rdb]
  LD_A [cl_rd]
  STA [cl_mc]
cl_rdm:
  LD_A [cl_mc]
  JNZ cl_rdmb
  JMP cl_rdme
cl_rdmb:
  LD_A [cl_rdb]
  LD_X 10
  ADD_A
  STA [cl_rdb]
  LD_A [cl_mc]
  LD_X 1
  SUB_A
  STA [cl_mc]
  JMP cl_rdm
cl_rdme:
  LD_A 1
  STA [cl_full]
  LD_A 0
  STA [cl_c]
cl_scan:
  LD_A [cl_c]
  STA [cl_sx+1]
cl_sx: LD_X 0
  LD_A [cl_rdb]
  ADD_A
  STA [cl_rdcell+1]
cl_rdcell: LD_A [board]
  JNZ cl_cellnz
  LD_A 0
  STA [cl_full]
  JMP cl_scandone
cl_cellnz:
  LD_A [cl_c]
  LD_X 1
  ADD_A
  STA [cl_c]
  LD_X 10
  SUB_A
  JNZ cl_scan
cl_scandone:
  LD_A [cl_full]
  JNZ cl_isfull
  ; row kept: copy rd -> wr, then wr--
  LD_A 0
  STA [cl_wrb]
  LD_A [cl_wr]
  STA [cl_mc]
cl_wrm:
  LD_A [cl_mc]
  JNZ cl_wrmb
  JMP cl_wrme
cl_wrmb:
  LD_A [cl_wrb]
  LD_X 10
  ADD_A
  STA [cl_wrb]
  LD_A [cl_mc]
  LD_X 1
  SUB_A
  STA [cl_mc]
  JMP cl_wrm
cl_wrme:
  LD_A 0
  STA [cl_c]
cl_copy:
  LD_A [cl_c]
  STA [cl_cs+1]
cl_cs: LD_X 0
  LD_A [cl_rdb]
  ADD_A
  STA [cl_csrc+1]
cl_csrc: LD_A [board]
  STA [cl_val]
  LD_A [cl_c]
  STA [cl_cd+1]
cl_cd: LD_X 0
  LD_A [cl_wrb]
  ADD_A
  STA [cl_cdst+1]
  LD_A [cl_val]
cl_cdst: STA [board]
  LD_A [cl_c]
  LD_X 1
  ADD_A
  STA [cl_c]
  LD_X 10
  SUB_A
  JNZ cl_copy
  LD_A [cl_wr]
  LD_X 1
  SUB_A
  STA [cl_wr]
  JMP cl_next
cl_isfull:
  LD_A 1
  STA [cl_any]
  LD_A [cl_lines]
  LD_X 1
  ADD_A
  STA [cl_lines]
cl_next:
  LD_A [cl_rd]
  LD_X 1
  SUB_A
  STA [cl_rd]
  LD_X 255
  SUB_A
  JNZ cl_loop
  ; clear leftover top rows 0..wr
  LD_A [cl_wr]
  LD_X 255
  SUB_A
  JNZ cl_doclear
  JMP cl_clret
cl_doclear:
  LD_A [cl_wr]
  LD_X 1
  ADD_A
  STA [cl_mc]
  LD_A 0
  STA [cl_cnt]
cl_cntm:
  LD_A [cl_mc]
  JNZ cl_cntmb
  JMP cl_cntme
cl_cntmb:
  LD_A [cl_cnt]
  LD_X 10
  ADD_A
  STA [cl_cnt]
  LD_A [cl_mc]
  LD_X 1
  SUB_A
  STA [cl_mc]
  JMP cl_cntm
cl_cntme:
  LD_A 0
  STA [cl_ci]
cl_clrloop:
  LD_A [cl_ci]
  STA [cl_cz+1]
  LD_A 0
cl_cz: STA [board]
  LD_A [cl_ci]
  LD_X 1
  ADD_A
  STA [cl_ci]
  LD_A [cl_cnt]
  STA [cl_cmp+1]
cl_cmp: LD_X 0
  LD_A [cl_ci]
  SUB_A
  JNZ cl_clrloop
cl_clret:
  ; If a line cleared: award points, redraw the score, and repaint the
  ; (shifted) board.  Otherwise skip all of that -- the locked cells are
  ; already on screen from the falling piece.
  LD_A [cl_any]
  JNZ dl_cleared
  JMP dl_spawn
dl_cleared:
  ; points to add to the hundreds digit: 1,3,5,8 for 1..4 lines
  LD_A [cl_lines]
  LD_X 1
  SUB_A
  JNZ dlp_n1
  LD_A 1
  JMP dlp_set
dlp_n1:
  LD_A [cl_lines]
  LD_X 2
  SUB_A
  JNZ dlp_n2
  LD_A 3
  JMP dlp_set
dlp_n2:
  LD_A [cl_lines]
  LD_X 3
  SUB_A
  JNZ dlp_n3
  LD_A 5
  JMP dlp_set
dlp_n3:
  LD_A 8
dlp_set:
  STA [sc_cnt]
  ; add sc_cnt to the hundreds digit, carrying into thousands (capped at 9)
dl_addloop:
  LD_A [sc_hu]
  LD_X 1
  ADD_A
  STA [sc_hu]
  LD_X 10
  SUB_A
  JNZ dl_nocarry
  LD_A 0
  STA [sc_hu]
  LD_A [sc_th]
  LD_X 1
  ADD_A
  STA [sc_th]
  LD_X 10
  SUB_A
  JNZ dl_nocarry
  LD_A 9
  STA [sc_th]
dl_nocarry:
  LD_A [sc_cnt]
  LD_X 1
  SUB_A
  STA [sc_cnt]
  JNZ dl_addloop
  ; redraw the score
  LD_A 2
  STA [sc_ret]
  JMP draw_score
sc_s2:
  ; repaint the shifted board
  JMP render_board
rb_site2:
dl_spawn:
  ; ---- spawn next piece ----
  LD_A 2
  STA [sp_ret]
  JMP spawn
sp_site2:
  JMP present_new

; =====================================================================
;  GAME OVER : draw the screen once, then wait for Start to restart
; =====================================================================
go_handle:
  LD_A [go_drawn]
  JNZ go_poll
  ; --- clear the screen ---
  LD_A $20
  STA [gcs_st+2]
  LD_A 0
  STA [gcs_st+1]
gcs_loop:
  LD_A 0
gcs_st: STA [$2000]
  LD_A [gcs_st+1]
  LD_X 1
  ADD_A
  STA [gcs_st+1]
  JNZ gcs_loop
  LD_A [gcs_st+2]
  LD_X 1
  ADD_A
  STA [gcs_st+2]
  LD_X $40
  SUB_A
  JNZ gcs_loop
  ; --- "GAME OVER" (game-over font, page $11) ---
  LD_A $11
  STA [str_page]
  LD_A str_gameover
  STA [strptr]
  LD_A 19
  STA [str_x]
  LD_A 44
  STA [str_y]
  LD_A 2
  STA [str_sc]
  LD_A 12
  STA [str_col]
  LD_A 4
  STA [str_ret]
  JMP draw_string
ds_s4:
  ; --- "PRESS START" (letter font, page $1F) ---
  LD_A $1F
  STA [str_page]
  LD_A str_press
  STA [strptr]
  LD_A 9
  STA [str_x]
  LD_A 72
  STA [str_y]
  LD_A 2
  STA [str_sc]
  LD_A 15
  STA [str_col]
  LD_A 5
  STA [str_ret]
  JMP draw_string
ds_s5:
  LD_A 1
  STA [go_drawn]
go_poll:
  RDIN
  LD_X 64
  SUB_A
  JNZ go_wait
  JMP init
go_wait:
  LD_A DLY_O
  STA [e_o]
e_ol:
  LD_A 0
  STA [e_i]
e_il:
  LD_A [e_i]
  LD_X 1
  SUB_A
  STA [e_i]
  JNZ e_il
  LD_A [e_o]
  LD_X 1
  SUB_A
  STA [e_o]
  JNZ e_ol
  JMP main_loop

; =====================================================================
;  DRAW_PIECE : draws the 4 cells of the current piece in draw_color
;  return: dp_ret (1 -> dp_site1, 2 -> dp_site2)
; =====================================================================
draw_piece:
  ; poff = cur_piece*32 + dpc_rot*8
  LD_A 0
  STA [dp_off]
  LD_A [cur_piece]
  STA [dp_mc]
dp_m32:
  LD_A [dp_mc]
  JNZ dp_m32b
  JMP dp_m32e
dp_m32b:
  LD_A [dp_off]
  LD_X 32
  ADD_A
  STA [dp_off]
  LD_A [dp_mc]
  LD_X 1
  SUB_A
  STA [dp_mc]
  JMP dp_m32
dp_m32e:
  LD_A [dpc_rot]
  STA [dp_mc]
dp_m8:
  LD_A [dp_mc]
  JNZ dp_m8b
  JMP dp_m8e
dp_m8b:
  LD_A [dp_off]
  LD_X 8
  ADD_A
  STA [dp_off]
  LD_A [dp_mc]
  LD_X 1
  SUB_A
  STA [dp_mc]
  JMP dp_m8
dp_m8e:
  LD_A 4
  STA [dp_cells]
dp_cell:
  ; dx
  LD_A [dp_off]
  STA [dp_rd1+1]
dp_rd1: LD_A [piecedata]
  STA [dp_dx]
  LD_A [dp_off]
  LD_X 1
  ADD_A
  STA [dp_off]
  ; dy
  LD_A [dp_off]
  STA [dp_rd2+1]
dp_rd2: LD_A [piecedata]
  STA [dp_dy]
  LD_A [dp_off]
  LD_X 1
  ADD_A
  STA [dp_off]
  ; realcol = dpc_col + dx - COLBIAS
  LD_A [dp_dx]
  STA [dp_cx+1]
dp_cx: LD_X 0
  LD_A [dpc_col]
  ADD_A
  LD_X COLBIAS
  SUB_A
  STA [dp_col]
  ; row = dpc_row + dy
  LD_A [dp_dy]
  STA [dp_cy+1]
dp_cy: LD_X 0
  LD_A [dpc_row]
  ADD_A
  STA [dp_row]
  ; blkx = ORIGINX + col*6
  LD_A 0
  STA [dp_px]
  LD_A [dp_col]
  STA [dp_mc]
dp_c6:
  LD_A [dp_mc]
  JNZ dp_c6b
  JMP dp_c6e
dp_c6b:
  LD_A [dp_px]
  LD_X 6
  ADD_A
  STA [dp_px]
  LD_A [dp_mc]
  LD_X 1
  SUB_A
  STA [dp_mc]
  JMP dp_c6
dp_c6e:
  LD_A [dp_px]
  LD_X ORIGINX
  ADD_A
  STA [blkx]
  ; blky = ORIGINY + row*6
  LD_A 0
  STA [dp_py]
  LD_A [dp_row]
  STA [dp_mc]
dp_r6:
  LD_A [dp_mc]
  JNZ dp_r6b
  JMP dp_r6e
dp_r6b:
  LD_A [dp_py]
  LD_X 6
  ADD_A
  STA [dp_py]
  LD_A [dp_mc]
  LD_X 1
  SUB_A
  STA [dp_mc]
  JMP dp_r6
dp_r6e:
  LD_A [dp_py]
  LD_X ORIGINY
  ADD_A
  STA [blky]
  ; idx = dp_row*10 + dp_col  (board cell index 0..199)
  LD_A 0
  STA [dp_idx]
  LD_A [dp_row]
  STA [dp_mc]
dp_i10:
  LD_A [dp_mc]
  JNZ dp_i10b
  JMP dp_i10e
dp_i10b:
  LD_A [dp_idx]
  LD_X 10
  ADD_A
  STA [dp_idx]
  LD_A [dp_mc]
  LD_X 1
  SUB_A
  STA [dp_mc]
  JMP dp_i10
dp_i10e:
  LD_A [dp_col]
  STA [dp_ax+1]
dp_ax: LD_X 0
  LD_A [dp_idx]
  ADD_A
  STA [dp_idx]
  ; ---- per-cell action by dp_mode ----
  ; mode 2: draw new cell + set its mark
  LD_A [dp_mode]
  LD_X 2
  SUB_A
  JNZ dpm_n2
  LD_A [dp_idx]
  STA [dp_mkw+1]
  LD_A 1
dp_mkw: STA [markbuf]
  JMP dp_dodraw
dpm_n2:
  ; mode 3: erase old cell only if its mark is clear (not covered by new)
  LD_A [dp_mode]
  LD_X 3
  SUB_A
  JNZ dpm_n3
  LD_A [dp_idx]
  STA [dp_mkr+1]
dp_mkr: LD_A [markbuf]
  JNZ dp_celldone
  JMP dp_dodraw
dpm_n3:
  ; mode 4: clear the mark, no drawing
  LD_A [dp_mode]
  LD_X 4
  SUB_A
  JNZ dp_dodraw         ; mode 1 (plain draw) falls through to draw
  LD_A [dp_idx]
  STA [dp_mkc+1]
  LD_A 0
dp_mkc: STA [markbuf]
  JMP dp_celldone
dp_dodraw:
  LD_A [draw_color]
  STA [blkc]
  LD_A 1
  STA [db_ret]
  JMP draw_block
dp_after:
dp_celldone:
  LD_A [dp_cells]
  LD_X 1
  SUB_A
  STA [dp_cells]
  JNZ dp_cell
dp_done:
  LD_A [dp_ret]
  LD_X 1
  SUB_A
  JNZ dp_dn1
  JMP dp_site1
dp_dn1:
  LD_A [dp_ret]
  LD_X 2
  SUB_A
  JNZ dp_dn2
  JMP dp_site2
dp_dn2:
  LD_A [dp_ret]
  LD_X 3
  SUB_A
  JNZ dp_dn3
  JMP dp_site3
dp_dn3:
  JMP dp_site4

; =====================================================================
;  DRAW_BLOCK : fill a 6x6 cell at (blkx,blky) with colour blkc
;  return: db_ret (1 -> dp_after, 2 -> rb_after)
;  Y and colour only change per row, so they are set per row, not per
;  pixel.  X advances by patching the LD_X immediate in place.  This is
;  the hottest routine, so the per-pixel work is kept minimal.
; =====================================================================
draw_block:
  LD_A 6
  STA [db_rc]
  LD_A [blky]
  STA [db_ly+1]        ; Y for this row
db_brow:
  LD_A 6
  STA [db_cc]
  LD_A [blkx]
  STA [db_lx+1]        ; X reset to left edge of the cell
db_ly: LD_Y 0          ; Y immediate, patched once per row
db_bcol:
  LD_A [blkc]
db_lx: LD_X 0          ; X immediate, incremented in place each pixel
  DRW
  ; X++  (patch the LD_X operand)
  LD_A [db_lx+1]
  LD_X 1
  ADD_A
  STA [db_lx+1]
  ; column counter--
  LD_A [db_cc]
  LD_X 1
  SUB_A
  STA [db_cc]
  JNZ db_bcol
  ; Y++  (patch the LD_Y operand)
  LD_A [db_ly+1]
  LD_X 1
  ADD_A
  STA [db_ly+1]
  ; row counter--
  LD_A [db_rc]
  LD_X 1
  SUB_A
  STA [db_rc]
  JNZ db_brow
  LD_A [db_ret]
  LD_X 1
  SUB_A
  JNZ db_dn1
  JMP dp_after
db_dn1:
  JMP rb_after

; =====================================================================
;  RENDER_BOARD : redraw all 200 cells (empty cells become background)
;  return: rb_ret (1 -> rb_site1, 2 -> rb_site2)
; =====================================================================
render_board:
  LD_A 0
  STA [rb_idx]
  STA [rb_r]
  LD_A ORIGINY
  STA [rb_py]
rb_rowloop:
  LD_A 0
  STA [rb_c]
  LD_A ORIGINX
  STA [rb_px]
rb_colloop:
  LD_A [rb_idx]
  STA [rb_rd+1]
rb_rd: LD_A [board]
  STA [blkc]
  LD_A [rb_px]
  STA [blkx]
  LD_A [rb_py]
  STA [blky]
  LD_A 2
  STA [db_ret]
  JMP draw_block
rb_after:
  LD_A [rb_idx]
  LD_X 1
  ADD_A
  STA [rb_idx]
  LD_A [rb_px]
  LD_X 6
  ADD_A
  STA [rb_px]
  LD_A [rb_c]
  LD_X 1
  ADD_A
  STA [rb_c]
  LD_X 10
  SUB_A
  JNZ rb_colloop
  LD_A [rb_py]
  LD_X 6
  ADD_A
  STA [rb_py]
  LD_A [rb_r]
  LD_X 1
  ADD_A
  STA [rb_r]
  LD_X 20
  SUB_A
  JNZ rb_rowloop
  JMP rb_site2         ; only do_lock calls render_board now

; =====================================================================
;  COLLIDES : tests piece cur_piece at (try_col,try_row,try_rot)
;  out: coll = 1 if any cell is off-board or overlaps, else 0
;  return: coll_ret (1..6 -> co_s1..co_s6, 7 -> co_s7)
; =====================================================================
collides:
  LD_A 0
  STA [coll]
  ; poff = cur_piece*32 + try_rot*8
  LD_A 0
  STA [co_off]
  LD_A [cur_piece]
  STA [co_mc]
co_m32:
  LD_A [co_mc]
  JNZ co_m32b
  JMP co_m32e
co_m32b:
  LD_A [co_off]
  LD_X 32
  ADD_A
  STA [co_off]
  LD_A [co_mc]
  LD_X 1
  SUB_A
  STA [co_mc]
  JMP co_m32
co_m32e:
  LD_A [try_rot]
  STA [co_mc]
co_m8:
  LD_A [co_mc]
  JNZ co_m8b
  JMP co_m8e
co_m8b:
  LD_A [co_off]
  LD_X 8
  ADD_A
  STA [co_off]
  LD_A [co_mc]
  LD_X 1
  SUB_A
  STA [co_mc]
  JMP co_m8
co_m8e:
  LD_A 4
  STA [co_cells]
co_cell:
  ; dx
  LD_A [co_off]
  STA [co_rd1+1]
co_rd1: LD_A [piecedata]
  STA [co_dx]
  LD_A [co_off]
  LD_X 1
  ADD_A
  STA [co_off]
  ; dy
  LD_A [co_off]
  STA [co_rd2+1]
co_rd2: LD_A [piecedata]
  STA [co_dy]
  LD_A [co_off]
  LD_X 1
  ADD_A
  STA [co_off]
  ; biased col c = try_col + dx
  LD_A [co_dx]
  STA [co_cx+1]
co_cx: LD_X 0
  LD_A [try_col]
  ADD_A
  STA [co_c]
  ; row r = try_row + dy
  LD_A [co_dy]
  STA [co_cy+1]
co_cy: LD_X 0
  LD_A [try_row]
  ADD_A
  STA [co_r]
  ; col_ok[c] ?
  LD_A [co_c]
  STA [co_ck+1]
co_ck: LD_A [col_ok]
  JNZ co_colok
  JMP co_hit
co_colok:
  ; row_ok[r] ?
  LD_A [co_r]
  STA [co_rk+1]
co_rk: LD_A [row_ok]
  JNZ co_rowok
  JMP co_hit
co_rowok:
  ; idx = r*10 + (c - COLBIAS)
  LD_A 0
  STA [co_idx]
  LD_A [co_r]
  STA [co_mc]
co_r10:
  LD_A [co_mc]
  JNZ co_r10b
  JMP co_r10e
co_r10b:
  LD_A [co_idx]
  LD_X 10
  ADD_A
  STA [co_idx]
  LD_A [co_mc]
  LD_X 1
  SUB_A
  STA [co_mc]
  JMP co_r10
co_r10e:
  LD_A [co_c]
  LD_X COLBIAS
  SUB_A
  STA [co_realc]
  STA [co_ax+1]
co_ax: LD_X 0
  LD_A [co_idx]
  ADD_A
  STA [co_idx]
  ; board[idx] != 0 ?
  LD_A [co_idx]
  STA [co_brd+1]
co_brd: LD_A [board]
  JNZ co_hit
  JMP co_next
co_hit:
  LD_A 1
  STA [coll]
  JMP co_done
co_next:
  LD_A [co_cells]
  LD_X 1
  SUB_A
  STA [co_cells]
  JNZ co_cell
co_done:
  LD_A [coll_ret]
  LD_X 1
  SUB_A
  JNZ co_rn1
  JMP co_s1
co_rn1:
  LD_A [coll_ret]
  LD_X 2
  SUB_A
  JNZ co_rn2
  JMP co_s2
co_rn2:
  LD_A [coll_ret]
  LD_X 3
  SUB_A
  JNZ co_rn3
  JMP co_s3
co_rn3:
  LD_A [coll_ret]
  LD_X 4
  SUB_A
  JNZ co_rn4
  JMP co_s4
co_rn4:
  LD_A [coll_ret]
  LD_X 5
  SUB_A
  JNZ co_rn5
  JMP co_s5
co_rn5:
  LD_A [coll_ret]
  LD_X 6
  SUB_A
  JNZ co_rn6
  JMP co_s6
co_rn6:
  JMP co_s7

; =====================================================================
;  SPAWN : place a new piece at the top; set gameover if it collides
;  return: sp_ret (1 -> sp_site1, 2 -> sp_site2)
; =====================================================================
spawn:
  ; current piece becomes the previewed "next"; pick a new next
  LD_A [next_piece]
  STA [cur_piece]
  LD_A [bagidx]
  STA [next_piece]
  LD_A COLBIAS
  LD_X 3
  ADD_A
  STA [cur_col]
  LD_A 0
  STA [cur_row]
  STA [cur_rot]
  ; game-over test
  LD_A [cur_col]
  STA [try_col]
  LD_A [cur_row]
  STA [try_row]
  LD_A [cur_rot]
  STA [try_rot]
  LD_A 7
  STA [coll_ret]
  JMP collides
co_s7:
  LD_A [coll]
  JNZ sp_over
  JMP sp_pv
sp_over:
  LD_A 1
  STA [gameover]
sp_pv:
  ; refresh the next-piece preview
  JMP draw_preview
sp_after_pv:
  LD_A [sp_ret]
  LD_X 1
  SUB_A
  JNZ sp_dn1
  JMP sp_site1
sp_dn1:
  JMP sp_site2

; =====================================================================
;  DRAW_STRING : render a glyph-index string at (str_x,str_y), scale
;  str_sc, colour str_col. strptr = low byte of the string in page $1F.
;  254 = space, 255 = end.  return: str_ret (1->ds_s1,2->ds_s2,3->ds_s3)
; =====================================================================
draw_string:
  ; the string and its font share a page (str_page)
  LD_A [str_page]
  STA [ds_rd+2]
  LD_A [str_x]
  STA [str_cx]
ds_loop:
  ; char = mem[str_page:strptr]
  LD_A [strptr]
  STA [ds_rd+1]
ds_rd: LD_A [font]
  STA [ds_char]
  LD_X 255
  SUB_A
  JNZ ds_notend
  JMP ds_end
ds_notend:
  LD_A [ds_char]
  LD_X 254
  SUB_A
  JNZ ds_draw
  JMP ds_advance
ds_draw:
  LD_A [ds_char]
  STA [g_idx]
  LD_A [str_cx]
  STA [g_x]
  LD_A [str_y]
  STA [g_y]
  LD_A [str_sc]
  STA [g_sc]
  LD_A [str_col]
  STA [g_col]
  LD_A [str_page]       ; glyphs live in the same page as the string
  STA [g_page]
  LD_A 0
  STA [g_bg]
  LD_A 1
  STA [gl_ret]
  JMP draw_glyph
gl_back:
ds_advance:
  ; cx += 5 * str_sc   (4-wide glyph + 1 gap)
  LD_A 0
  STA [ds_adv]
  LD_A 5
  STA [ds_mc]
ds_advm:
  LD_A [ds_mc]
  JNZ ds_advmb
  JMP ds_advme
ds_advmb:
  LD_A [str_sc]
  STA [ds_sx+1]
ds_sx: LD_X 0
  LD_A [ds_adv]
  ADD_A
  STA [ds_adv]
  LD_A [ds_mc]
  LD_X 1
  SUB_A
  STA [ds_mc]
  JMP ds_advm
ds_advme:
  LD_A [ds_adv]
  STA [ds_cxx+1]
ds_cxx: LD_X 0
  LD_A [str_cx]
  ADD_A
  STA [str_cx]
  ; strptr++
  LD_A [strptr]
  LD_X 1
  ADD_A
  STA [strptr]
  JMP ds_loop
ds_end:
  LD_A [str_ret]
  LD_X 1
  SUB_A
  JNZ ds_rn1
  JMP ds_s1
ds_rn1:
  LD_A [str_ret]
  LD_X 2
  SUB_A
  JNZ ds_rn2
  JMP ds_s2
ds_rn2:
  LD_A [str_ret]
  LD_X 3
  SUB_A
  JNZ ds_rn3
  JMP ds_s3
ds_rn3:
  LD_A [str_ret]
  LD_X 4
  SUB_A
  JNZ ds_rn4
  JMP ds_s4
ds_rn4:
  JMP ds_s5

; =====================================================================
;  DRAW_GLYPH : draw glyph g_idx at (g_x,g_y), scale g_sc, colour g_col.
;  Font is 4 wide x 5 tall, one byte per pixel.  (single caller)
; =====================================================================
draw_glyph:
  ; select font page (high byte of the glyph read)
  LD_A [g_page]
  STA [gl_rd+2]
  ; gl_base = g_idx * 20
  LD_A 0
  STA [gl_base]
  LD_A [g_idx]
  STA [gl_mc]
gl_m20:
  LD_A [gl_mc]
  JNZ gl_m20b
  JMP gl_m20e
gl_m20b:
  LD_A [gl_base]
  LD_X 20
  ADD_A
  STA [gl_base]
  LD_A [gl_mc]
  LD_X 1
  SUB_A
  STA [gl_mc]
  JMP gl_m20
gl_m20e:
  LD_A [g_y]
  STA [gl_py]
  LD_A 5
  STA [gl_rcount]
gl_rowloop:
  LD_A [g_x]
  STA [gl_px]
  LD_A 4
  STA [gl_ccount]
gl_colloop:
  LD_A [gl_base]
  STA [gl_rd+1]
gl_rd: LD_A [font]
  JNZ gl_pix_on
  LD_A [g_bg]            ; off pixel -> background colour (opaque)
  JMP gl_pix_set
gl_pix_on:
  LD_A [g_col]
gl_pix_set:
  STA [f_c]
  LD_A [gl_px]
  STA [f_x]
  LD_A [gl_py]
  STA [f_y]
  LD_A [g_sc]
  STA [f_sz]
  LD_A 1
  STA [fb_ret]
  JMP fill_blk
fb_back:
gl_adv:
  ; gl_base++
  LD_A [gl_base]
  LD_X 1
  ADD_A
  STA [gl_base]
  ; px += g_sc
  LD_A [g_sc]
  STA [gl_sx+1]
gl_sx: LD_X 0
  LD_A [gl_px]
  ADD_A
  STA [gl_px]
  ; col--
  LD_A [gl_ccount]
  LD_X 1
  SUB_A
  STA [gl_ccount]
  JNZ gl_colloop
  ; py += g_sc
  LD_A [g_sc]
  STA [gl_sy+1]
gl_sy: LD_X 0
  LD_A [gl_py]
  ADD_A
  STA [gl_py]
  ; row--
  LD_A [gl_rcount]
  LD_X 1
  SUB_A
  STA [gl_rcount]
  JNZ gl_rowloop
  LD_A [gl_ret]
  LD_X 1
  SUB_A
  JNZ gl_dn1
  JMP gl_back
gl_dn1:
  JMP gl_back2

; =====================================================================
;  FILL_BLK : fill an f_sz x f_sz block at (f_x,f_y) with colour f_c.
;  (single caller: draw_glyph)
; =====================================================================
fill_blk:
  LD_A [f_sz]
  STA [fb_rc]
  LD_A [f_y]
  STA [fb_cy]
fb_row:
  LD_A [f_sz]
  STA [fb_cc]
  LD_A [f_x]
  STA [fb_cx]
fb_col:
  LD_A [fb_cx]
  STA [fb_lx+1]
fb_lx: LD_X 0
  LD_A [fb_cy]
  STA [fb_ly+1]
fb_ly: LD_Y 0
  LD_A [f_c]
  DRW
  LD_A [fb_cx]
  LD_X 1
  ADD_A
  STA [fb_cx]
  LD_A [fb_cc]
  LD_X 1
  SUB_A
  STA [fb_cc]
  JNZ fb_col
  LD_A [fb_cy]
  LD_X 1
  ADD_A
  STA [fb_cy]
  LD_A [fb_rc]
  LD_X 1
  SUB_A
  STA [fb_rc]
  JNZ fb_row
  LD_A [fb_ret]
  LD_X 1
  SUB_A
  JNZ fb_dn1
  JMP fb_back
fb_dn1:
  LD_A [fb_ret]
  LD_X 2
  SUB_A
  JNZ fb_dn2
  JMP pv_after
fb_dn2:
  JMP bp_after

; =====================================================================
;  DRAW_BOX_PIECE : draw piece bp_piece (rotation 0) inside the preview
;  box at (PVX,PVY) using colour bp_color.  (single caller: draw_preview)
; =====================================================================
draw_box_piece:
  ; off = bp_piece * 32   (rotation 0)
  LD_A 0
  STA [bp_off]
  LD_A [bp_piece]
  STA [bp_mc]
bp_m32:
  LD_A [bp_mc]
  JNZ bp_m32b
  JMP bp_m32e
bp_m32b:
  LD_A [bp_off]
  LD_X 32
  ADD_A
  STA [bp_off]
  LD_A [bp_mc]
  LD_X 1
  SUB_A
  STA [bp_mc]
  JMP bp_m32
bp_m32e:
  ; per-piece centring shift: centre the rot0 shape in the 24x24 box
  ; (shifttab holds 7 x-shifts at offset 0, then 7 y-shifts at offset 8)
  LD_A [bp_piece]
  STA [bxr+1]
bxr: LD_A [shifttab]
  STA [bp_xsh]
  LD_A [bp_piece]
  LD_X 8
  ADD_A
  STA [byr+1]
byr: LD_A [shifttab]
  STA [bp_ysh]
  LD_A 4
  STA [bp_cells]
bp_cell:
  ; dx
  LD_A [bp_off]
  STA [bp_rd1+1]
bp_rd1: LD_A [piecedata]
  STA [bp_dx]
  LD_A [bp_off]
  LD_X 1
  ADD_A
  STA [bp_off]
  ; dy
  LD_A [bp_off]
  STA [bp_rd2+1]
bp_rd2: LD_A [piecedata]
  STA [bp_dy]
  LD_A [bp_off]
  LD_X 1
  ADD_A
  STA [bp_off]
  ; f_x = PVX + xshift + dx*6
  LD_A [bp_xsh]
  STA [bp_px]
  LD_A [bp_dx]
  STA [bp_mc]
bp_c6:
  LD_A [bp_mc]
  JNZ bp_c6b
  JMP bp_c6e
bp_c6b:
  LD_A [bp_px]
  LD_X 6
  ADD_A
  STA [bp_px]
  LD_A [bp_mc]
  LD_X 1
  SUB_A
  STA [bp_mc]
  JMP bp_c6
bp_c6e:
  LD_A [bp_px]
  LD_X PVX
  ADD_A
  STA [f_x]
  ; f_y = PVY + yshift + dy*6
  LD_A [bp_ysh]
  STA [bp_py]
  LD_A [bp_dy]
  STA [bp_mc]
bp_r6:
  LD_A [bp_mc]
  JNZ bp_r6b
  JMP bp_r6e
bp_r6b:
  LD_A [bp_py]
  LD_X 6
  ADD_A
  STA [bp_py]
  LD_A [bp_mc]
  LD_X 1
  SUB_A
  STA [bp_mc]
  JMP bp_r6
bp_r6e:
  LD_A [bp_py]
  LD_X PVY
  ADD_A
  STA [f_y]
  ; fill the 6x6 cell
  LD_A 6
  STA [f_sz]
  LD_A [bp_color]
  STA [f_c]
  LD_A 3
  STA [fb_ret]
  JMP fill_blk
bp_after:
  LD_A [bp_cells]
  LD_X 1
  SUB_A
  STA [bp_cells]
  JNZ bp_cell
  JMP pv_drawn

; =====================================================================
;  DRAW_PREVIEW : clear the preview box and draw next_piece in it.
;  (single caller: spawn)
; =====================================================================
draw_preview:
  ; clear the box background (24x24)
  LD_A PVX
  STA [f_x]
  LD_A PVY
  STA [f_y]
  LD_A 24
  STA [f_sz]
  LD_A BOXBG
  STA [f_c]
  LD_A 2
  STA [fb_ret]
  JMP fill_blk
pv_after:
  ; draw the next piece in the box
  LD_A [next_piece]
  STA [bp_piece]
  LD_A [next_piece]
  LD_X 9
  ADD_A
  STA [bp_color]
  JMP draw_box_piece
pv_drawn:
  JMP sp_after_pv

; =====================================================================
;  DRAW_SCORE : draw the 4 BCD digits (sc_th,sc_hu,sc_te,sc_on, which are
;  consecutive in memory) at (SCX,SCY), scale 2, from the digit font in
;  page $10.  return: sc_ret (1 -> sc_s1, 2 -> sc_s2)
; =====================================================================
draw_score:
  LD_A SCY
  STA [g_y]
  LD_A 2
  STA [g_sc]
  LD_A 7
  STA [g_col]
  LD_A $10
  STA [g_page]
  LD_A 0
  STA [g_bg]
  LD_A 2
  STA [gl_ret]
  LD_A SCX
  STA [g_x]
  LD_A sc_th             ; low byte of the first digit's address
  STA [scg_rd+1]
  LD_A 4
  STA [sc_i]
sc_dloop:
scg_rd: LD_A [sc_th]     ; read current digit (address low byte patched)
  STA [g_idx]
  JMP draw_glyph
gl_back2:
  ; next digit (sc_th,sc_hu,sc_te,sc_on are consecutive)
  LD_A [scg_rd+1]
  LD_X 1
  ADD_A
  STA [scg_rd+1]
  ; advance x by one digit (4*2 + 2 gap)
  LD_A [g_x]
  LD_X 10
  ADD_A
  STA [g_x]
  LD_A [sc_i]
  LD_X 1
  SUB_A
  STA [sc_i]
  JNZ sc_dloop
  LD_A [sc_ret]
  LD_X 1
  SUB_A
  JNZ sc_rdn1
  JMP sc_s1
sc_rdn1:
  JMP sc_s2

; =====================================================================
;  DRAW_BAR : draw the 2px vertical separator at x=BARX, full height.
;  (single caller: init)
; =====================================================================
draw_bar:
  LD_A 0
  STA [bar_y]
bar_loop:
  LD_A [bar_y]
  STA [bar_ly+1]
bar_ly: LD_Y 0
  LD_A BARCOL
  LD_X BARX
  DRW
  LD_X BARX+1
  DRW
  LD_A [bar_y]
  LD_X 1
  ADD_A
  STA [bar_y]
  LD_X 128
  SUB_A
  JNZ bar_loop
  JMP bar_ret

; =====================================================================
;  DATA
; =====================================================================

; --- digit font 0-9, 4 wide x 5 tall, one byte per pixel (page aligned) ---
ORG $1000
digitfont:
  DB 1,1,1,0, 1,0,1,0, 1,0,1,0, 1,0,1,0, 1,1,1,0   ; 0
  DB 0,1,0,0, 1,1,0,0, 0,1,0,0, 0,1,0,0, 1,1,1,0   ; 1
  DB 1,1,1,0, 0,0,1,0, 1,1,1,0, 1,0,0,0, 1,1,1,0   ; 2
  DB 1,1,1,0, 0,0,1,0, 1,1,1,0, 0,0,1,0, 1,1,1,0   ; 3
  DB 1,0,1,0, 1,0,1,0, 1,1,1,0, 0,0,1,0, 0,0,1,0   ; 4
  DB 1,1,1,0, 1,0,0,0, 1,1,1,0, 0,0,1,0, 1,1,1,0   ; 5
  DB 1,1,1,0, 1,0,0,0, 1,1,1,0, 1,0,1,0, 1,1,1,0   ; 6
  DB 1,1,1,0, 0,0,1,0, 0,0,1,0, 0,0,1,0, 0,0,1,0   ; 7
  DB 1,1,1,0, 1,0,1,0, 1,1,1,0, 1,0,1,0, 1,1,1,0   ; 8
  DB 1,1,1,0, 1,0,1,0, 1,1,1,0, 0,0,1,0, 1,1,1,0   ; 9

; --- game-over font (G,A,M,E,O,V,R) + "GAME OVER" string, page $11 ---
;     (these letters are not in the main font; kept in their own page so a
;     single draw_string call can render the whole message)
ORG $1100
gofont:
  DB 0,1,1,1, 1,0,0,0, 1,0,1,1, 1,0,0,1, 0,1,1,1   ; 0 G
  DB 0,1,1,0, 1,0,0,1, 1,1,1,1, 1,0,0,1, 1,0,0,1   ; 1 A
  DB 1,0,0,1, 1,1,1,1, 1,1,1,1, 1,0,0,1, 1,0,0,1   ; 2 M
  DB 1,1,1,1, 1,0,0,0, 1,1,1,0, 1,0,0,0, 1,1,1,1   ; 3 E
  DB 0,1,1,0, 1,0,0,1, 1,0,0,1, 1,0,0,1, 0,1,1,0   ; 4 O
  DB 1,0,0,1, 1,0,0,1, 1,0,0,1, 1,0,0,1, 0,1,1,0   ; 5 V
  DB 1,1,1,0, 1,0,0,1, 1,1,1,0, 1,0,1,0, 1,0,0,1   ; 6 R
ORG $1190
str_gameover: DB 0,1,2,3,254,4,5,3,6,255           ; GAME OVER

; --- preview centring shifts (pixels) for pieces I,O,T,S,Z,J,L (rot 0) ---
;     x-shifts at offset 0..6, y-shifts at offset 8..14
ORG $1200
shifttab:
  DB 0,0,3,3,3,3,3        ; x: I O T S Z J L
  DB 0                    ; (offset 7 padding)
  DB 3,6,6,6,6,6,6        ; y: I O T S Z J L

; --- mark buffer: 1 byte per board cell, used to make piece moves
;     flicker-free (new cells are marked before old cells are erased).
;     Page aligned; stays all-zero between refreshes. ---
ORG $1900
markbuf:

; --- board: 10 wide x 20 tall, one colour byte per cell (page aligned) ---
ORG $1A00
board:

; --- piece data: [piece*32 + rot*8] = dx0,dy0,dx1,dy1,dx2,dy2,dx3,dy3 ---
ORG $1B00
piecedata:
  ; I
  DB 0,1, 1,1, 2,1, 3,1
  DB 2,0, 2,1, 2,2, 2,3
  DB 0,2, 1,2, 2,2, 3,2
  DB 1,0, 1,1, 1,2, 1,3
  ; O
  DB 1,0, 2,0, 1,1, 2,1
  DB 1,0, 2,0, 1,1, 2,1
  DB 1,0, 2,0, 1,1, 2,1
  DB 1,0, 2,0, 1,1, 2,1
  ; T
  DB 1,0, 0,1, 1,1, 2,1
  DB 1,0, 1,1, 2,1, 1,2
  DB 0,1, 1,1, 2,1, 1,2
  DB 1,0, 0,1, 1,1, 1,2
  ; S
  DB 1,0, 2,0, 0,1, 1,1
  DB 1,0, 1,1, 2,1, 2,2
  DB 1,1, 2,1, 0,2, 1,2
  DB 0,0, 0,1, 1,1, 1,2
  ; Z
  DB 0,0, 1,0, 1,1, 2,1
  DB 2,0, 1,1, 2,1, 1,2
  DB 0,1, 1,1, 1,2, 2,2
  DB 1,0, 0,1, 1,1, 0,2
  ; J
  DB 0,0, 0,1, 1,1, 2,1
  DB 1,0, 2,0, 1,1, 1,2
  DB 0,1, 1,1, 2,1, 2,2
  DB 1,0, 1,1, 0,2, 1,2
  ; L
  DB 2,0, 0,1, 1,1, 2,1
  DB 1,0, 1,1, 1,2, 2,2
  DB 0,1, 1,1, 2,1, 0,2
  DB 0,0, 1,0, 1,1, 1,2

; --- col_ok: 1 for biased columns 64..73 (real 0..9), else 0 ---
ORG $1C00
col_ok:
ORG $1C40
  DB 1,1,1,1,1,1,1,1,1,1

; --- row_ok: 1 for rows 0..19, else 0 ---
ORG $1D00
row_ok:
  DB 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1

; --- variables ---
ORG $1E00
cur_piece:  DB 0
cur_rot:    DB 0
cur_col:    DB 0
cur_row:    DB 0
try_col:    DB 0
try_row:    DB 0
try_rot:    DB 0
draw_color: DB 0
blkx:       DB 0
blky:       DB 0
blkc:       DB 0
coll:       DB 0
coll_ret:   DB 0
bagidx:     DB 0
grav_cnt:   DB 0
in_cur:     DB 0
in_prev:    DB 0
gameover:   DB 0
sp_ret:     DB 0
rb_ret:     DB 0
dp_ret:     DB 0
db_ret:     DB 0
bm_ret:     DB 0
drawn_col:  DB 0
drawn_row:  DB 0
drawn_rot:  DB 0
dpc_col:    DB 0
dpc_row:    DB 0
dpc_rot:    DB 0

dp_off:     DB 0
dp_mc:      DB 0
dp_cells:   DB 0
dp_dx:      DB 0
dp_dy:      DB 0
dp_col:     DB 0
dp_row:     DB 0
dp_px:      DB 0
dp_py:      DB 0
dp_idx:     DB 0
dp_mode:    DB 0

db_rc:      DB 0
db_cc:      DB 0
db_cx:      DB 0
db_cy:      DB 0

rb_idx:     DB 0
rb_r:       DB 0
rb_c:       DB 0
rb_px:      DB 0
rb_py:      DB 0

co_off:     DB 0
co_mc:      DB 0
co_cells:   DB 0
co_dx:      DB 0
co_dy:      DB 0
co_c:       DB 0
co_r:       DB 0
co_realc:   DB 0
co_idx:     DB 0

lk_color:   DB 0
lk_off:     DB 0
lk_mc:      DB 0
lk_cells:   DB 0
lk_dx:      DB 0
lk_dy:      DB 0
lk_c:       DB 0
lk_r:       DB 0
lk_idx:     DB 0

cl_wr:      DB 0
cl_rd:      DB 0
cl_rdb:     DB 0
cl_wrb:     DB 0
cl_mc:      DB 0
cl_full:    DB 0
cl_c:       DB 0
cl_val:     DB 0
cl_cnt:     DB 0
cl_ci:      DB 0
cl_any:     DB 0

ib_i:       DB 0
d_o:        DB 0
d_i:        DB 0
e_o:        DB 0
e_i:        DB 0

; title-screen text engine
strptr:     DB 0
str_x:      DB 0
str_y:      DB 0
str_sc:     DB 0
str_col:    DB 0
str_ret:    DB 0
str_page:   DB 0
str_cx:     DB 0
go_drawn:   DB 0
ds_char:    DB 0
ds_adv:     DB 0
ds_mc:      DB 0
g_idx:      DB 0
g_x:        DB 0
g_y:        DB 0
g_sc:       DB 0
g_col:      DB 0
g_page:     DB 0
g_bg:       DB 0
gl_ret:     DB 0
gl_base:    DB 0
gl_mc:      DB 0
gl_py:      DB 0
gl_px:      DB 0
gl_rcount:  DB 0
gl_ccount:  DB 0
f_x:        DB 0
f_y:        DB 0
f_sz:       DB 0
f_c:        DB 0
fb_ret:     DB 0
fb_rc:      DB 0
fb_cc:      DB 0
fb_cx:      DB 0
fb_cy:      DB 0

; next-piece preview + scoreboard
next_piece: DB 0
bp_piece:   DB 0
bp_color:   DB 0
bp_off:     DB 0
bp_mc:      DB 0
bp_cells:   DB 0
bp_dx:      DB 0
bp_dy:      DB 0
bp_px:      DB 0
bp_py:      DB 0
bp_xsh:     DB 0
bp_ysh:     DB 0
cl_lines:   DB 0
sc_ret:     DB 0
sc_cnt:     DB 0
sc_i:       DB 0
bar_y:      DB 0
; the 4 score digits MUST stay consecutive and in this order (draw_score
; steps through them by incrementing an address low byte)
sc_th:      DB 0
sc_hu:      DB 0
sc_te:      DB 0
sc_on:      DB 0

; --- 4x5 font, one byte per pixel; 11 glyphs x 20 bytes (page aligned) ---
ORG $1F00
font:
  DB 1,1,1,0, 1,0,0,1, 1,0,0,1, 1,0,0,1, 1,1,1,0   ; 0 D
  DB 1,1,1,0, 1,0,0,1, 1,1,1,0, 1,0,1,0, 1,0,0,1   ; 1 R
  DB 0,1,1,0, 1,0,0,1, 1,1,1,1, 1,0,0,1, 1,0,0,1   ; 2 A
  DB 0,1,1,1, 1,0,0,0, 1,0,1,1, 1,0,0,1, 0,1,1,1   ; 3 G
  DB 0,1,1,0, 1,0,0,1, 1,0,0,1, 1,0,0,1, 0,1,1,0   ; 4 O
  DB 1,0,0,1, 1,1,0,1, 1,0,1,1, 1,0,0,1, 1,0,0,1   ; 5 N
  DB 1,1,1,1, 0,1,1,0, 0,1,1,0, 0,1,1,0, 0,1,1,0   ; 6 T
  DB 1,1,1,1, 1,0,0,0, 1,1,1,0, 1,0,0,0, 1,1,1,1   ; 7 E
  DB 1,1,1,1, 0,1,1,0, 0,1,1,0, 0,1,1,0, 1,1,1,1   ; 8 I
  DB 0,1,1,1, 1,0,0,0, 0,1,1,0, 0,0,0,1, 1,1,1,0   ; 9 S
  DB 1,1,1,0, 1,0,0,1, 1,1,1,0, 1,0,0,0, 1,0,0,0   ; 10 P

; --- strings: glyph indices, 254 = space, 255 = end (kept in page $1F) ---
ORG $1FE0
str_falling: DB 0,1,2,3,4,5,255
str_blocks: DB 6,7,6,1,8,9,255
str_press:  DB 10,1,7,9,9,254,9,6,2,1,6,255
