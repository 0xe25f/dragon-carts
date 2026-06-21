; =====================================================================
;  DoverPaint Standalone for the Dragon Palm
;
;  A full drawing cartridge for the 11-opcode Dragon Palm CPU.
;
;  Controls:
;    D-pad        Move the cursor guide.
;    U            Draw with the selected tool.
;    U + D-pad    Move and draw.
;    K            Next colour.
;    K + Left     Previous colour.
;    K + Right    Next colour.
;    K + Up       Previous tool.
;    K + Down     Next tool.
;    START        Clear the page and redraw the interface.
;
;  Tools:
;    PEN          One pixel.
;    BOX          Two by two block.
;    BAR          Three-pixel horizontal stroke.
;    ERASE        Two by two black eraser.
;
;  The cursor itself does not draw over artwork.  A top-edge X guide and
;  left-edge Y guide show the live position without damaging the canvas.
; =====================================================================

; =====================================================================
;  BOOT / SCREEN SETUP
; =====================================================================
ORG $0000
start:
  LD_A 64
  STA [paint_x]
  LD_A 72
  STA [paint_y]
  LD_A 64
  STA [old_x]
  LD_A 72
  STA [old_y]
  LD_A 12
  STA [paint_colour]
  LD_A 0
  STA [paint_tool]

redraw_all:
  LD_A 0
  STA [vram_byte]
  JMP fill_vram

after_clear:
  ; Header band.
  LD_A 0
  STA [rect_x]
  STA [rect_y]
  LD_A 128
  STA [rect_w]
  LD_A 16
  STA [rect_h]
  LD_A 1
  STA [rect_color]
  LD_A 1
  STA [rect_ret]
  JMP draw_rect

rect_site1:
  ; X guide rail.
  LD_A 0
  STA [rect_x]
  LD_A 15
  STA [rect_y]
  LD_A 128
  STA [rect_w]
  LD_A 1
  STA [rect_h]
  LD_A 6
  STA [rect_color]
  LD_A 2
  STA [rect_ret]
  JMP draw_rect

rect_site2:
  ; Draw the 16-colour palette.
  LD_A 0
  STA [pal_i]
  STA [pal_x]

palette_loop:
  LD_A [pal_x]
  STA [rect_x]
  LD_A 10
  STA [rect_y]
  LD_A 8
  STA [rect_w]
  LD_A 4
  STA [rect_h]
  LD_A [pal_i]
  STA [rect_color]
  LD_A 3
  STA [rect_ret]
  JMP draw_rect

rect_site3:
  LD_A [pal_i]
  LD_X 1
  ADD_A
  STA [pal_i]
  LD_X 16
  SUB_A
  JNZ palette_more
  JMP draw_title

palette_more:
  LD_A [pal_x]
  LD_X 8
  ADD_A
  STA [pal_x]
  JMP palette_loop

draw_title:
  LD_A str_title
  STA [strptr]
  LD_A 2
  STA [str_x]
  LD_A 2
  STA [str_y]
  LD_A 1
  STA [str_sc]
  LD_A 14
  STA [str_col]
  LD_A 1
  STA [str_bg]
  LD_A 1
  STA [str_ret]
  JMP draw_string

str_site1:
  LD_A str_tool
  STA [strptr]
  LD_A 64
  STA [str_x]
  LD_A 2
  STA [str_y]
  LD_A 1
  STA [str_sc]
  LD_A 15
  STA [str_col]
  LD_A 1
  STA [str_bg]
  LD_A 2
  STA [str_ret]
  JMP draw_string

str_site2:
  LD_A 1
  STA [status_ret]
  JMP draw_status

status_site:
  LD_A [status_ret]
  LD_X 1
  SUB_A
  JNZ status_control_done
  LD_A [paint_colour]
  STA [mark_val]
  LD_A 15
  STA [mark_color]
  LD_A 3
  STA [mark_ret]
  JMP draw_colour_mark

status_control_done:
  JMP wait_release_control

mark_site3:
  LD_A [paint_x]
  STA [old_x]
  LD_A [paint_y]
  STA [old_y]
  LD_A 3
  STA [guide_ret]
  JMP draw_guides

guide_site3:
  JMP main_loop

; =====================================================================
;  MAIN LOOP AND INPUT
; =====================================================================
main_loop:
  RDIN
  STA [in_cur]

  LD_A [in_cur]
  LD_X 64
  SUB_A
  JNZ check_tool_prev
  JMP wait_release_start

check_tool_prev:
  LD_A [in_cur]
  LD_X 33
  SUB_A
  JNZ check_tool_next
  JMP tool_prev

check_tool_next:
  LD_A [in_cur]
  LD_X 34
  SUB_A
  JNZ check_colour_prev
  JMP tool_next

check_colour_prev:
  LD_A [in_cur]
  LD_X 36
  SUB_A
  JNZ check_colour_next_combo
  JMP colour_prev

check_colour_next_combo:
  LD_A [in_cur]
  LD_X 40
  SUB_A
  JNZ check_colour_next
  JMP colour_next

check_colour_next:
  LD_A [in_cur]
  LD_X 32
  SUB_A
  JNZ check_draw_up
  JMP colour_next

check_draw_up:
  LD_A [in_cur]
  LD_X 17
  SUB_A
  JNZ check_draw_down
  JMP move_up_draw

check_draw_down:
  LD_A [in_cur]
  LD_X 18
  SUB_A
  JNZ check_draw_left
  JMP move_down_draw

check_draw_left:
  LD_A [in_cur]
  LD_X 20
  SUB_A
  JNZ check_draw_right
  JMP move_left_draw

check_draw_right:
  LD_A [in_cur]
  LD_X 24
  SUB_A
  JNZ check_draw
  JMP move_right_draw

check_draw:
  LD_A [in_cur]
  LD_X 16
  SUB_A
  JNZ check_up
  JMP do_paint

check_up:
  LD_A [in_cur]
  LD_X 1
  SUB_A
  JNZ check_down
  JMP move_up

check_down:
  LD_A [in_cur]
  LD_X 2
  SUB_A
  JNZ check_left
  JMP move_down

check_left:
  LD_A [in_cur]
  LD_X 4
  SUB_A
  JNZ check_right
  JMP move_left

check_right:
  LD_A [in_cur]
  LD_X 8
  SUB_A
  JNZ idle_delay
  JMP move_right

idle_delay:
  JMP frame_delay

wait_release_start:
  RDIN
  JNZ wait_release_start
  JMP redraw_all

wait_release_control:
  RDIN
  JNZ wait_release_control
  JMP main_loop

; =====================================================================
;  COLOUR AND TOOL CONTROLS
; =====================================================================
colour_next:
  LD_A [paint_colour]
  STA [old_colour]
  LD_A [paint_colour]
  LD_X 1
  ADD_A
  STA [paint_colour]
  LD_X 16
  SUB_A
  JNZ update_colour_mark
  LD_A 0
  STA [paint_colour]
  JMP update_colour_mark

colour_prev:
  LD_A [paint_colour]
  STA [old_colour]
  LD_A [paint_colour]
  JNZ colour_prev_dec
  LD_A 15
  STA [paint_colour]
  JMP update_colour_mark

colour_prev_dec:
  LD_A [paint_colour]
  LD_X 1
  SUB_A
  STA [paint_colour]

update_colour_mark:
  LD_A [old_colour]
  STA [mark_val]
  LD_A 1
  STA [mark_color]
  LD_A 1
  STA [mark_ret]
  JMP draw_colour_mark

mark_site1:
  LD_A [paint_colour]
  STA [mark_val]
  LD_A 15
  STA [mark_color]
  LD_A 2
  STA [mark_ret]
  JMP draw_colour_mark

mark_site2:
  JMP wait_release_control

tool_next:
  LD_A [paint_tool]
  LD_X 1
  ADD_A
  STA [paint_tool]
  LD_X 4
  SUB_A
  JNZ redraw_tool_status
  LD_A 0
  STA [paint_tool]
  JMP redraw_tool_status

tool_prev:
  LD_A [paint_tool]
  JNZ tool_prev_dec
  LD_A 3
  STA [paint_tool]
  JMP redraw_tool_status

tool_prev_dec:
  LD_A [paint_tool]
  LD_X 1
  SUB_A
  STA [paint_tool]

redraw_tool_status:
  LD_A 2
  STA [status_ret]
  JMP draw_status

; =====================================================================
;  MOVEMENT
; =====================================================================
move_up:
  LD_A [paint_y]
  LD_X 16
  SUB_A
  JNZ move_up_ok
  JMP frame_delay
move_up_ok:
  LD_A [paint_y]
  LD_X 1
  SUB_A
  STA [paint_y]
  LD_A 1
  STA [guide_ret]
  JMP draw_guides

move_down:
  LD_A [paint_y]
  LD_X 127
  SUB_A
  JNZ move_down_ok
  JMP frame_delay
move_down_ok:
  LD_A [paint_y]
  LD_X 1
  ADD_A
  STA [paint_y]
  LD_A 1
  STA [guide_ret]
  JMP draw_guides

move_left:
  LD_A [paint_x]
  LD_X 1
  SUB_A
  JNZ move_left_ok
  JMP frame_delay
move_left_ok:
  LD_A [paint_x]
  LD_X 1
  SUB_A
  STA [paint_x]
  LD_A 1
  STA [guide_ret]
  JMP draw_guides

move_right:
  LD_A [paint_x]
  LD_X 127
  SUB_A
  JNZ move_right_ok
  JMP frame_delay
move_right_ok:
  LD_A [paint_x]
  LD_X 1
  ADD_A
  STA [paint_x]
  LD_A 1
  STA [guide_ret]
  JMP draw_guides

move_up_draw:
  LD_A [paint_y]
  LD_X 16
  SUB_A
  JNZ move_up_draw_ok
  JMP do_paint
move_up_draw_ok:
  LD_A [paint_y]
  LD_X 1
  SUB_A
  STA [paint_y]
  LD_A 2
  STA [guide_ret]
  JMP draw_guides

move_down_draw:
  LD_A [paint_y]
  LD_X 127
  SUB_A
  JNZ move_down_draw_ok
  JMP do_paint
move_down_draw_ok:
  LD_A [paint_y]
  LD_X 1
  ADD_A
  STA [paint_y]
  LD_A 2
  STA [guide_ret]
  JMP draw_guides

move_left_draw:
  LD_A [paint_x]
  LD_X 1
  SUB_A
  JNZ move_left_draw_ok
  JMP do_paint
move_left_draw_ok:
  LD_A [paint_x]
  LD_X 1
  SUB_A
  STA [paint_x]
  LD_A 2
  STA [guide_ret]
  JMP draw_guides

move_right_draw:
  LD_A [paint_x]
  LD_X 127
  SUB_A
  JNZ move_right_draw_ok
  JMP do_paint
move_right_draw_ok:
  LD_A [paint_x]
  LD_X 1
  ADD_A
  STA [paint_x]
  LD_A 2
  STA [guide_ret]
  JMP draw_guides

guide_site1:
  JMP frame_delay

guide_site2:
  JMP do_paint

; =====================================================================
;  PAINT TOOLS
; =====================================================================
do_paint:
  LD_A [paint_tool]
  JNZ paint_not_pen
  JMP paint_pen

paint_not_pen:
  LD_A [paint_tool]
  LD_X 1
  SUB_A
  JNZ paint_not_box
  JMP paint_box

paint_not_box:
  LD_A [paint_tool]
  LD_X 2
  SUB_A
  JNZ paint_erase
  JMP paint_bar

paint_pen:
  LD_A [paint_x]
  STA [pen_x+1]
  LD_A [paint_y]
  STA [pen_y+1]
  LD_A [paint_colour]
pen_x:
  LD_X 0
pen_y:
  LD_Y 0
  DRW
  JMP frame_delay

paint_box:
  LD_A [paint_x]
  STA [box_x0+1]
  STA [box_x2+1]
  LD_X 1
  ADD_A
  STA [box_x1+1]
  STA [box_x3+1]
  LD_A [paint_y]
  STA [box_y0+1]
  STA [box_y1+1]
  LD_X 1
  ADD_A
  STA [box_y2+1]
  STA [box_y3+1]
  LD_A [paint_colour]
box_x0:
  LD_X 0
box_y0:
  LD_Y 0
  DRW
box_x1:
  LD_X 0
box_y1:
  LD_Y 0
  DRW
box_x2:
  LD_X 0
box_y2:
  LD_Y 0
  DRW
box_x3:
  LD_X 0
box_y3:
  LD_Y 0
  DRW
  JMP frame_delay

paint_bar:
  LD_A [paint_x]
  STA [bar_x0+1]
  LD_X 1
  ADD_A
  STA [bar_x1+1]
  LD_A [paint_x]
  LD_X 2
  ADD_A
  STA [bar_x2+1]
  LD_A [paint_y]
  STA [bar_y0+1]
  STA [bar_y1+1]
  STA [bar_y2+1]
  LD_A [paint_colour]
bar_x0:
  LD_X 0
bar_y0:
  LD_Y 0
  DRW
bar_x1:
  LD_X 0
bar_y1:
  LD_Y 0
  DRW
bar_x2:
  LD_X 0
bar_y2:
  LD_Y 0
  DRW
  JMP frame_delay

paint_erase:
  LD_A [paint_x]
  STA [eras_x0+1]
  STA [eras_x2+1]
  LD_X 1
  ADD_A
  STA [eras_x1+1]
  STA [eras_x3+1]
  LD_A [paint_y]
  STA [eras_y0+1]
  STA [eras_y1+1]
  LD_X 1
  ADD_A
  STA [eras_y2+1]
  STA [eras_y3+1]
  LD_A 0
eras_x0:
  LD_X 0
eras_y0:
  LD_Y 0
  DRW
eras_x1:
  LD_X 0
eras_y1:
  LD_Y 0
  DRW
eras_x2:
  LD_X 0
eras_y2:
  LD_Y 0
  DRW
eras_x3:
  LD_X 0
eras_y3:
  LD_Y 0
  DRW
  JMP frame_delay

; =====================================================================
;  UI HELPERS
; =====================================================================
draw_status:
  LD_A 88
  STA [rect_x]
  LD_A 2
  STA [rect_y]
  LD_A 40
  STA [rect_w]
  LD_A 6
  STA [rect_h]
  LD_A 1
  STA [rect_color]
  LD_A 4
  STA [rect_ret]
  JMP draw_rect

rect_site4:
  LD_A [paint_tool]
  JNZ status_not_pen
  LD_A str_pen
  JMP status_set_string
status_not_pen:
  LD_A [paint_tool]
  LD_X 1
  SUB_A
  JNZ status_not_box
  LD_A str_box
  JMP status_set_string
status_not_box:
  LD_A [paint_tool]
  LD_X 2
  SUB_A
  JNZ status_erase
  LD_A str_bar
  JMP status_set_string
status_erase:
  LD_A str_erase

status_set_string:
  STA [strptr]
  LD_A 90
  STA [str_x]
  LD_A 2
  STA [str_y]
  LD_A 1
  STA [str_sc]
  LD_A 14
  STA [str_col]
  LD_A 1
  STA [str_bg]
  LD_A 3
  STA [str_ret]
  JMP draw_string

str_site3:
  JMP status_site

draw_colour_mark:
  LD_A 0
  STA [mark_x]
  LD_A [mark_val]
  STA [mark_count]
mark_calc:
  LD_A [mark_count]
  JNZ mark_more
  JMP mark_draw
mark_more:
  LD_A [mark_x]
  LD_X 8
  ADD_A
  STA [mark_x]
  LD_A [mark_count]
  LD_X 1
  SUB_A
  STA [mark_count]
  JMP mark_calc

mark_draw:
  LD_A [mark_x]
  STA [mark_lx+1]
  LD_A 8
  STA [mark_count]
mark_loop:
  LD_A [mark_color]
mark_lx:
  LD_X 0
  LD_Y 9
  DRW
  LD_A [mark_lx+1]
  LD_X 1
  ADD_A
  STA [mark_lx+1]
  LD_A [mark_count]
  LD_X 1
  SUB_A
  STA [mark_count]
  JNZ mark_loop
  LD_A [mark_ret]
  LD_X 1
  SUB_A
  JNZ mark_ret2
  JMP mark_site1
mark_ret2:
  LD_A [mark_ret]
  LD_X 2
  SUB_A
  JNZ mark_ret3
  JMP mark_site2
mark_ret3:
  JMP mark_site3

draw_guides:
  LD_A [old_x]
  STA [guide_old_x+1]
  LD_A [old_y]
  STA [guide_old_y+1]
  LD_A [paint_x]
  STA [guide_new_x+1]
  LD_A [paint_y]
  STA [guide_new_y+1]
  LD_A 6
guide_old_x:
  LD_X 0
  LD_Y 15
  DRW
  LD_A 0
  LD_X 0
guide_old_y:
  LD_Y 0
  DRW
  LD_A 14
guide_new_x:
  LD_X 0
  LD_Y 15
  DRW
  LD_A 14
  LD_X 0
guide_new_y:
  LD_Y 0
  DRW
  LD_A [paint_x]
  STA [old_x]
  LD_A [paint_y]
  STA [old_y]
  LD_A [guide_ret]
  LD_X 1
  SUB_A
  JNZ guide_ret2
  JMP guide_site1
guide_ret2:
  LD_A [guide_ret]
  LD_X 2
  SUB_A
  JNZ guide_ret3
  JMP guide_site2
guide_ret3:
  JMP guide_site3

; =====================================================================
;  SHARED DRAWING ROUTINES
; =====================================================================
fill_vram:
  LD_A $20
  STA [fv_st+2]
  LD_A 0
  STA [fv_st+1]
fv_loop:
  LD_A [vram_byte]
fv_st:
  STA [$2000]
  LD_A [fv_st+1]
  LD_X 1
  ADD_A
  STA [fv_st+1]
  JNZ fv_loop
  LD_A [fv_st+2]
  LD_X 1
  ADD_A
  STA [fv_st+2]
  LD_X $40
  SUB_A
  JNZ fv_loop
  JMP after_clear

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
dr_xld:
  LD_X 0
dr_yld:
  LD_Y 0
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
  JNZ dr_r2
  JMP rect_site1
dr_r2:
  LD_A [rect_ret]
  LD_X 2
  SUB_A
  JNZ dr_r3
  JMP rect_site2
dr_r3:
  LD_A [rect_ret]
  LD_X 3
  SUB_A
  JNZ dr_r4
  JMP rect_site3
dr_r4:
  JMP rect_site4

draw_string:
  LD_A [str_x]
  STA [str_cx]
ds_loop:
  LD_A [strptr]
  STA [ds_rd+1]
ds_rd:
  LD_A [$1F00]
  STA [ds_char]
  LD_X 255
  SUB_A
  JNZ ds_not_end
  JMP ds_end
ds_not_end:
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
  LD_A [str_bg]
  STA [g_bg]
  JMP draw_glyph

glyph_back:
ds_advance:
  LD_A 0
  STA [ds_adv]
  LD_A 5
  STA [ds_mc]
ds_adv_loop:
  LD_A [ds_mc]
  JNZ ds_adv_more
  JMP ds_adv_done
ds_adv_more:
  LD_A [str_sc]
  STA [ds_scale_x+1]
ds_scale_x:
  LD_X 0
  LD_A [ds_adv]
  ADD_A
  STA [ds_adv]
  LD_A [ds_mc]
  LD_X 1
  SUB_A
  STA [ds_mc]
  JMP ds_adv_loop
ds_adv_done:
  LD_A [ds_adv]
  STA [ds_add_x+1]
ds_add_x:
  LD_X 0
  LD_A [str_cx]
  ADD_A
  STA [str_cx]
  LD_A [strptr]
  LD_X 1
  ADD_A
  STA [strptr]
  JMP ds_loop

ds_end:
  LD_A [str_ret]
  LD_X 1
  SUB_A
  JNZ ds_r2
  JMP str_site1
ds_r2:
  LD_A [str_ret]
  LD_X 2
  SUB_A
  JNZ ds_r3
  JMP str_site2
ds_r3:
  JMP str_site3

draw_glyph:
  LD_A 0
  STA [gl_base]
  LD_A [g_idx]
  STA [gl_mc]
gl_mul5:
  LD_A [gl_mc]
  JNZ gl_mul5_more
  JMP gl_mul5_done
gl_mul5_more:
  LD_A [gl_base]
  LD_X 5
  ADD_A
  STA [gl_base]
  LD_A [gl_mc]
  LD_X 1
  SUB_A
  STA [gl_mc]
  JMP gl_mul5
gl_mul5_done:
  LD_A [g_y]
  STA [gl_py]
  LD_A 5
  STA [gl_rows]
gl_row:
  LD_A [gl_base]
  STA [gl_font_rd+1]
gl_font_rd:
  LD_A [font]
  STA [gl_mask]
  LD_A [g_x]
  STA [gl_px]
  LD_A 0
  STA [gl_col]
gl_col_loop:
  LD_A 0
  STA [gl_maskoff]
  LD_A [gl_mask]
  STA [gl_mc]
gl_mul4:
  LD_A [gl_mc]
  JNZ gl_mul4_more
  JMP gl_mul4_done
gl_mul4_more:
  LD_A [gl_maskoff]
  LD_X 4
  ADD_A
  STA [gl_maskoff]
  LD_A [gl_mc]
  LD_X 1
  SUB_A
  STA [gl_mc]
  JMP gl_mul4
gl_mul4_done:
  LD_A [gl_col]
  STA [gl_col_x+1]
gl_col_x:
  LD_X 0
  LD_A [gl_maskoff]
  ADD_A
  STA [gl_pix_rd+1]
gl_pix_rd:
  LD_A [mask_pixels]
  JNZ gl_on
  LD_A [g_bg]
  JMP gl_colour_set
gl_on:
  LD_A [g_col]
gl_colour_set:
  STA [f_c]
  LD_A [gl_px]
  STA [f_x]
  LD_A [gl_py]
  STA [f_y]
  LD_A [str_sc]
  STA [f_sz]
  JMP fill_blk

fill_back:
  LD_A [str_sc]
  STA [gl_sx+1]
gl_sx:
  LD_X 0
  LD_A [gl_px]
  ADD_A
  STA [gl_px]
  LD_A [gl_col]
  LD_X 1
  ADD_A
  STA [gl_col]
  LD_X 4
  SUB_A
  JNZ gl_col_loop
  LD_A [str_sc]
  STA [gl_sy+1]
gl_sy:
  LD_X 0
  LD_A [gl_py]
  ADD_A
  STA [gl_py]
  LD_A [gl_base]
  LD_X 1
  ADD_A
  STA [gl_base]
  LD_A [gl_rows]
  LD_X 1
  SUB_A
  STA [gl_rows]
  JNZ gl_row
  JMP glyph_back

fill_blk:
  LD_A [f_sz]
  STA [fb_rows]
  LD_A [f_y]
  STA [fb_cy]
fb_row:
  LD_A [f_sz]
  STA [fb_cols]
  LD_A [f_x]
  STA [fb_cx]
fb_col:
  LD_A [fb_cx]
  STA [fb_lx+1]
fb_lx:
  LD_X 0
  LD_A [fb_cy]
  STA [fb_ly+1]
fb_ly:
  LD_Y 0
  LD_A [f_c]
  DRW
  LD_A [fb_cx]
  LD_X 1
  ADD_A
  STA [fb_cx]
  LD_A [fb_cols]
  LD_X 1
  SUB_A
  STA [fb_cols]
  JNZ fb_col
  LD_A [fb_cy]
  LD_X 1
  ADD_A
  STA [fb_cy]
  LD_A [fb_rows]
  LD_X 1
  SUB_A
  STA [fb_rows]
  JNZ fb_row
  JMP fill_back

frame_delay:
  LD_A 1
  STA [delay_o]
fd_outer:
  LD_A 0
  STA [delay_i]
fd_inner:
  LD_A [delay_i]
  LD_X 1
  SUB_A
  STA [delay_i]
  JNZ fd_inner
  LD_A [delay_o]
  LD_X 1
  SUB_A
  STA [delay_o]
  JNZ fd_outer
  JMP main_loop

; =====================================================================
;  FONT SUPPORT TABLES
; =====================================================================
ORG $1D00
mask_pixels:
  DB 0,0,0,0
  DB 0,0,0,1
  DB 0,0,1,0
  DB 0,0,1,1
  DB 0,1,0,0
  DB 0,1,0,1
  DB 0,1,1,0
  DB 0,1,1,1
  DB 1,0,0,0
  DB 1,0,0,1
  DB 1,0,1,0
  DB 1,0,1,1
  DB 1,1,0,0
  DB 1,1,0,1
  DB 1,1,1,0
  DB 1,1,1,1

; =====================================================================
;  VARIABLES
; =====================================================================
ORG $1E00
paint_x:       DB 0
paint_y:       DB 0
old_x:         DB 0
old_y:         DB 0
paint_colour:  DB 0
old_colour:    DB 0
paint_tool:    DB 0
in_cur:        DB 0
vram_byte:     DB 0

rect_x:        DB 0
rect_y:        DB 0
rect_w:        DB 0
rect_h:        DB 0
rect_color:    DB 0
rect_ret:      DB 0
dr_wcnt:       DB 0
dr_hcnt:       DB 0

pal_i:         DB 0
pal_x:         DB 0
status_ret:    DB 0
guide_ret:     DB 0

mark_val:      DB 0
mark_color:    DB 0
mark_ret:      DB 0
mark_x:        DB 0
mark_count:    DB 0

strptr:        DB 0
str_x:         DB 0
str_y:         DB 0
str_sc:        DB 0
str_col:       DB 0
str_bg:        DB 0
str_ret:       DB 0
str_cx:        DB 0
ds_char:       DB 0
ds_adv:        DB 0
ds_mc:         DB 0

g_idx:         DB 0
g_x:           DB 0
g_y:           DB 0
g_sc:          DB 0
g_col:         DB 0
g_bg:          DB 0
gl_base:       DB 0
gl_mc:         DB 0
gl_py:         DB 0
gl_px:         DB 0
gl_rows:       DB 0
gl_mask:       DB 0
gl_col:        DB 0
gl_maskoff:    DB 0

f_x:           DB 0
f_y:           DB 0
f_sz:          DB 0
f_c:           DB 0
fb_rows:       DB 0
fb_cols:       DB 0
fb_cx:         DB 0
fb_cy:         DB 0

delay_o:       DB 0
delay_i:       DB 0

; =====================================================================
;  4x5 FONT AS ROW MASKS, GLYPHS 0-30
; =====================================================================
ORG $1F00
font:
  DB %1110,%1001,%1001,%1001,%1110 ; 0
  DB %0100,%1100,%0100,%0100,%1110 ; 1
  DB %1110,%0001,%1110,%1000,%1111 ; 2
  DB %1110,%0001,%0110,%0001,%1110 ; 3
  DB %1001,%1001,%1111,%0001,%0001 ; 4
  DB %1111,%1000,%1110,%0001,%1110 ; 5
  DB %0111,%1000,%1110,%1001,%0110 ; 6
  DB %1111,%0001,%0010,%0100,%0100 ; 7
  DB %1110,%1001,%1110,%1001,%1110 ; 8
  DB %1110,%1001,%0111,%0001,%1110 ; 9
  DB %0110,%1001,%1111,%1001,%1001 ; A
  DB %1110,%1001,%1110,%1001,%1110 ; B
  DB %0111,%1000,%1000,%1000,%0111 ; C
  DB %1110,%1001,%1001,%1001,%1110 ; D
  DB %1111,%1000,%1110,%1000,%1111 ; E
  DB %1111,%1000,%1110,%1000,%1000 ; F
  DB %0111,%1000,%1011,%1001,%0111 ; G
  DB %1001,%1001,%1111,%1001,%1001 ; H
  DB %1110,%0100,%0100,%0100,%1110 ; I
  DB %1001,%1010,%1100,%1010,%1001 ; K
  DB %1000,%1000,%1000,%1000,%1111 ; L
  DB %1001,%1111,%1111,%1001,%1001 ; M
  DB %1001,%1101,%1011,%1001,%1001 ; N
  DB %0110,%1001,%1001,%1001,%0110 ; O
  DB %1110,%1001,%1110,%1000,%1000 ; P
  DB %1110,%1001,%1110,%1010,%1001 ; R
  DB %0111,%1000,%0110,%0001,%1110 ; S
  DB %1111,%0100,%0100,%0100,%0100 ; T
  DB %1001,%1001,%1001,%1001,%0110 ; U
  DB %1001,%1001,%1001,%0110,%0110 ; V
  DB %1001,%0110,%0110,%0110,%1001 ; X

; =====================================================================
;  STRINGS, GLYPH INDICES, 254 = SPACE, 255 = END
; =====================================================================
ORG $1FA0
str_title: DB 13,23,29,14,25,24,10,18,22,27,255
str_tool:  DB 27,23,23,20,255
str_pen:   DB 24,14,22,255
str_box:   DB 11,23,30,255
str_bar:   DB 11,10,25,255
str_erase: DB 14,25,10,26,14,255
