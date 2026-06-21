; =====================================================================
;  DragonScene for the Dragon Palm
;
;  A tiny demoscene-style visual cart inspired by the old Amiga pirate
;  scene intros: colour-cycling logo, raster bands, starfield and scroller.
;  No sound hardware is documented for Dragon Palm, so this cart makes the
;  pixels do all the shouting.
; =====================================================================

; =====================================================================
;  BOOT
; =====================================================================
ORG $0000
start:
  LD_A 10
  STA [title_col]
  STA [bar_c0]
  LD_A 11
  STA [bar_c1]
  LD_A 12
  STA [bar_c2]
  LD_A 13
  STA [bar_c3]
  LD_A 14
  STA [bar_c4]
  LD_A 15
  STA [bar_c5]
  LD_A 4
  STA [scroll_x]
  LD_A 8
  STA [beam_x]
  LD_A 0
  STA [scene_mode]
  STA [switch_count]
  STA [hyp_phase]
  STA [scope_phase]
  STA [shape_ridx]
  STA [dragon_ridx]
  LD_A 9
  STA [hyp_col]
  LD_A 10
  STA [scope_col]
  LD_A 1
  STA [clear_ret]
  LD_A $11
  STA [vram_byte]
  JMP fill_vram

after_clear:
  LD_A 0
  STA [rect_x]
  STA [rect_y]
  LD_A 128
  STA [rect_w]
  LD_A 14
  STA [rect_h]
  LD_A 3
  STA [rect_color]
  LD_A 1
  STA [rect_ret]
  JMP draw_rect

rect_site1:
  LD_A 0
  STA [rect_x]
  LD_A 120
  STA [rect_y]
  LD_A 128
  STA [rect_w]
  LD_A 8
  STA [rect_h]
  LD_A 2
  STA [rect_color]
  LD_A 2
  STA [rect_ret]
  JMP draw_rect

rect_site2:
  LD_A 0
  STA [rect_x]
  LD_A 14
  STA [rect_y]
  LD_A 2
  STA [rect_w]
  LD_A 106
  STA [rect_h]
  LD_A 6
  STA [rect_color]
  LD_A 3
  STA [rect_ret]
  JMP draw_rect

rect_site3:
  LD_A 126
  STA [rect_x]
  LD_A 14
  STA [rect_y]
  LD_A 2
  STA [rect_w]
  LD_A 106
  STA [rect_h]
  LD_A 6
  STA [rect_color]
  LD_A 4
  STA [rect_ret]
  JMP draw_rect

rect_site4:
  LD_A str_title
  STA [strptr]
  LD_A 9
  STA [str_x]
  LD_A 2
  STA [str_y]
  LD_A 2
  STA [str_sc]
  LD_A 14
  STA [str_col]
  LD_A 3
  STA [str_bg]
  LD_A 1
  STA [str_ret]
  JMP draw_string

str_site1:
  LD_A str_scroll
  STA [strptr]
  LD_A 14
  STA [str_x]
  LD_A 122
  STA [str_y]
  LD_A 1
  STA [str_sc]
  LD_A 15
  STA [str_col]
  LD_A 2
  STA [str_bg]
  LD_A 4
  STA [str_ret]
  JMP draw_string

str_site4:
  JMP draw_bars

str_site5:
  JMP draw_hypno_rings

; =====================================================================
;  MAIN ANIMATION LOOP
; =====================================================================
main_loop:
  LD_A [title_col]
  LD_X 1
  ADD_A
  STA [title_col]
  LD_X 16
  SUB_A
  JNZ title_colour_ok
  LD_A 10
  STA [title_col]

title_colour_ok:
  LD_A [switch_count]
  LD_X 1
  ADD_A
  STA [switch_count]
  LD_X 160
  SUB_A
  JNZ no_scene_switch
  JMP switch_scene

no_scene_switch:
  LD_A [scene_mode]
  JNZ main_not_intro
  JMP animate_beam

main_not_intro:
  LD_A [scene_mode]
  LD_X 1
  SUB_A
  JNZ main_not_hypno
  JMP hypno_loop

main_not_hypno:
  LD_A [scene_mode]
  LD_X 2
  SUB_A
  JNZ main_not_shapes
  JMP shapes_loop

main_not_shapes:
  LD_A [scene_mode]
  LD_X 3
  SUB_A
  JNZ main_dragon
  JMP scope_loop

main_dragon:
  JMP dragon_loop

str_site2:
  JMP rotate_bars

switch_scene:
  LD_A 0
  STA [switch_count]
  LD_A [scene_mode]
  LD_X 1
  ADD_A
  STA [scene_mode]
  LD_X 5
  SUB_A
  JNZ switch_mode_ok
  LD_A 0
  STA [scene_mode]
switch_mode_ok:
  LD_A 0
  STA [hyp_phase]
  STA [scope_phase]
  STA [shape_ridx]
  STA [dragon_ridx]
  LD_A 9
  STA [hyp_col]
  LD_A 10
  STA [scope_col]
  LD_A [scene_mode]
  LD_X 1
  ADD_A
  STA [clear_ret]
  LD_A $11
  STA [vram_byte]
  LD_A [scene_mode]
  LD_X 4
  SUB_A
  JNZ switch_clear
  LD_A $77
  STA [vram_byte]
switch_clear:
  JMP fill_vram

rotate_bars:
  LD_A [bar_c0]
  STA [temp_col]
  LD_A [bar_c1]
  STA [bar_c0]
  LD_A [bar_c2]
  STA [bar_c1]
  LD_A [bar_c3]
  STA [bar_c2]
  LD_A [bar_c4]
  STA [bar_c3]
  LD_A [bar_c5]
  STA [bar_c4]
  LD_A [temp_col]
  STA [bar_c5]
  JMP draw_bars

animate_beam:
  LD_A [beam_x]
  STA [beam_old0+1]
  STA [beam_old1+1]
  STA [beam_old2+1]
  STA [beam_old3+1]
  STA [beam_old4+1]
  STA [beam_old5+1]
  LD_A [bar_c0]
beam_old0:
  LD_X 0
  LD_Y 24
  DRW
  LD_A [bar_c1]
beam_old1:
  LD_X 0
  LD_Y 30
  DRW
  LD_A [bar_c2]
beam_old2:
  LD_X 0
  LD_Y 36
  DRW
  LD_A [bar_c3]
beam_old3:
  LD_X 0
  LD_Y 42
  DRW
  LD_A [bar_c4]
beam_old4:
  LD_X 0
  LD_Y 48
  DRW
  LD_A [bar_c5]
beam_old5:
  LD_X 0
  LD_Y 54
  DRW

  LD_A [beam_x]
  LD_X 2
  ADD_A
  STA [beam_x]
  LD_X 120
  SUB_A
  JNZ beam_ok
  LD_A 8
  STA [beam_x]
beam_ok:
  LD_A [beam_x]
  STA [beam_new0+1]
  STA [beam_new1+1]
  STA [beam_new2+1]
  STA [beam_new3+1]
  STA [beam_new4+1]
  STA [beam_new5+1]
  LD_A [title_col]
beam_new0:
  LD_X 0
  LD_Y 24
  DRW
  LD_A 15
beam_new1:
  LD_X 0
  LD_Y 30
  DRW
  LD_A [title_col]
beam_new2:
  LD_X 0
  LD_Y 36
  DRW
  LD_A 15
beam_new3:
  LD_X 0
  LD_Y 42
  DRW
  LD_A [title_col]
beam_new4:
  LD_X 0
  LD_Y 48
  DRW
  LD_A 15
beam_new5:
  LD_X 0
  LD_Y 54
  DRW
  JMP update_stars

draw_bars:
  LD_A 8
  STA [rect_x]
  LD_A 23
  STA [rect_y]
  LD_A 112
  STA [rect_w]
  LD_A 4
  STA [rect_h]
  LD_A [bar_c0]
  STA [rect_color]
  LD_A 5
  STA [rect_ret]
  JMP draw_rect

rect_site5:
  LD_A 8
  STA [rect_x]
  LD_A 29
  STA [rect_y]
  LD_A 112
  STA [rect_w]
  LD_A 4
  STA [rect_h]
  LD_A [bar_c1]
  STA [rect_color]
  LD_A 6
  STA [rect_ret]
  JMP draw_rect

rect_site6:
  LD_A 8
  STA [rect_x]
  LD_A 35
  STA [rect_y]
  LD_A 112
  STA [rect_w]
  LD_A 4
  STA [rect_h]
  LD_A [bar_c2]
  STA [rect_color]
  LD_A 7
  STA [rect_ret]
  JMP draw_rect

rect_site7:
  LD_A 8
  STA [rect_x]
  LD_A 41
  STA [rect_y]
  LD_A 112
  STA [rect_w]
  LD_A 4
  STA [rect_h]
  LD_A [bar_c3]
  STA [rect_color]
  LD_A 8
  STA [rect_ret]
  JMP draw_rect

rect_site8:
  LD_A 8
  STA [rect_x]
  LD_A 47
  STA [rect_y]
  LD_A 112
  STA [rect_w]
  LD_A 4
  STA [rect_h]
  LD_A [bar_c4]
  STA [rect_color]
  LD_A 9
  STA [rect_ret]
  JMP draw_rect

rect_site9:
  LD_A 8
  STA [rect_x]
  LD_A 53
  STA [rect_y]
  LD_A 112
  STA [rect_w]
  LD_A 4
  STA [rect_h]
  LD_A [bar_c5]
  STA [rect_color]
  LD_A 10
  STA [rect_ret]
  JMP draw_rect

rect_site10:
  JMP update_stars

; =====================================================================
;  STARFIELD
; =====================================================================
update_stars:
s0_xe:
  LD_X 9
s0_ye:
  LD_Y 61
  LD_A 1
  DRW
  LD_A [s0_ye+1]
  LD_X 1
  ADD_A
  STA [s0_ye+1]
  STA [s0_yd+1]
  LD_X 118
  SUB_A
  JNZ s0_nowrap
  LD_A 56
  STA [s0_ye+1]
  STA [s0_yd+1]
s0_nowrap:
s0_xd:
  LD_X 9
s0_yd:
  LD_Y 61
  LD_A 15
  DRW

s1_xe:
  LD_X 22
s1_ye:
  LD_Y 76
  LD_A 1
  DRW
  LD_A [s1_ye+1]
  LD_X 1
  ADD_A
  STA [s1_ye+1]
  STA [s1_yd+1]
  LD_X 118
  SUB_A
  JNZ s1_nowrap
  LD_A 58
  STA [s1_ye+1]
  STA [s1_yd+1]
s1_nowrap:
s1_xd:
  LD_X 22
s1_yd:
  LD_Y 76
  LD_A 14
  DRW

s2_xe:
  LD_X 35
s2_ye:
  LD_Y 93
  LD_A 1
  DRW
  LD_A [s2_ye+1]
  LD_X 1
  ADD_A
  STA [s2_ye+1]
  STA [s2_yd+1]
  LD_X 118
  SUB_A
  JNZ s2_nowrap
  LD_A 57
  STA [s2_ye+1]
  STA [s2_yd+1]
s2_nowrap:
s2_xd:
  LD_X 35
s2_yd:
  LD_Y 93
  LD_A 13
  DRW

s3_xe:
  LD_X 47
s3_ye:
  LD_Y 66
  LD_A 1
  DRW
  LD_A [s3_ye+1]
  LD_X 1
  ADD_A
  STA [s3_ye+1]
  STA [s3_yd+1]
  LD_X 118
  SUB_A
  JNZ s3_nowrap
  LD_A 59
  STA [s3_ye+1]
  STA [s3_yd+1]
s3_nowrap:
s3_xd:
  LD_X 47
s3_yd:
  LD_Y 66
  LD_A 12
  DRW

s4_xe:
  LD_X 58
s4_ye:
  LD_Y 111
  LD_A 1
  DRW
  LD_A [s4_ye+1]
  LD_X 1
  ADD_A
  STA [s4_ye+1]
  STA [s4_yd+1]
  LD_X 118
  SUB_A
  JNZ s4_nowrap
  LD_A 60
  STA [s4_ye+1]
  STA [s4_yd+1]
s4_nowrap:
s4_xd:
  LD_X 58
s4_yd:
  LD_Y 111
  LD_A 15
  DRW

s5_xe:
  LD_X 73
s5_ye:
  LD_Y 82
  LD_A 1
  DRW
  LD_A [s5_ye+1]
  LD_X 1
  ADD_A
  STA [s5_ye+1]
  STA [s5_yd+1]
  LD_X 118
  SUB_A
  JNZ s5_nowrap
  LD_A 56
  STA [s5_ye+1]
  STA [s5_yd+1]
s5_nowrap:
s5_xd:
  LD_X 73
s5_yd:
  LD_Y 82
  LD_A 14
  DRW

s6_xe:
  LD_X 86
s6_ye:
  LD_Y 101
  LD_A 1
  DRW
  LD_A [s6_ye+1]
  LD_X 1
  ADD_A
  STA [s6_ye+1]
  STA [s6_yd+1]
  LD_X 118
  SUB_A
  JNZ s6_nowrap
  LD_A 58
  STA [s6_ye+1]
  STA [s6_yd+1]
s6_nowrap:
s6_xd:
  LD_X 86
s6_yd:
  LD_Y 101
  LD_A 13
  DRW

s7_xe:
  LD_X 101
s7_ye:
  LD_Y 70
  LD_A 1
  DRW
  LD_A [s7_ye+1]
  LD_X 1
  ADD_A
  STA [s7_ye+1]
  STA [s7_yd+1]
  LD_X 118
  SUB_A
  JNZ s7_nowrap
  LD_A 57
  STA [s7_ye+1]
  STA [s7_yd+1]
s7_nowrap:
s7_xd:
  LD_X 101
s7_yd:
  LD_Y 70
  LD_A 12
  DRW

s8_xe:
  LD_X 114
s8_ye:
  LD_Y 88
  LD_A 1
  DRW
  LD_A [s8_ye+1]
  LD_X 1
  ADD_A
  STA [s8_ye+1]
  STA [s8_yd+1]
  LD_X 118
  SUB_A
  JNZ s8_nowrap
  LD_A 59
  STA [s8_ye+1]
  STA [s8_yd+1]
s8_nowrap:
s8_xd:
  LD_X 114
s8_yd:
  LD_Y 88
  LD_A 15
  DRW

s9_xe:
  LD_X 121
s9_ye:
  LD_Y 105
  LD_A 1
  DRW
  LD_A [s9_ye+1]
  LD_X 1
  ADD_A
  STA [s9_ye+1]
  STA [s9_yd+1]
  LD_X 118
  SUB_A
  JNZ s9_nowrap
  LD_A 60
  STA [s9_ye+1]
  STA [s9_yd+1]
s9_nowrap:
s9_xd:
  LD_X 121
s9_yd:
  LD_Y 105
  LD_A 14
  DRW

  JMP draw_scroller

; =====================================================================
;  SCROLLER
; =====================================================================
draw_scroller:
  ; Fast scroller glint: the text is drawn once at boot.  Each frame only
  ; erases and redraws a two-pixel light running under it.
  LD_A [scroll_x]
  STA [sc_old_x+1]
  LD_A [scroll_x]
  LD_X 1
  ADD_A
  STA [sc_old2_x+1]
  LD_A 2
sc_old_x:
  LD_X 0
  LD_Y 127
  DRW
  LD_A 2
sc_old2_x:
  LD_X 0
  LD_Y 127
  DRW

  LD_A [scroll_x]
  LD_X 1
  ADD_A
  STA [scroll_x]
  LD_X 124
  SUB_A
  JNZ scroll_ok
  LD_A 4
  STA [scroll_x]
scroll_ok:
  LD_A [scroll_x]
  STA [sc_new_x+1]
  LD_A [scroll_x]
  LD_X 1
  ADD_A
  STA [sc_new2_x+1]
  LD_A [title_col]
sc_new_x:
  LD_X 0
  LD_Y 127
  DRW
  LD_A [bar_c0]
sc_new2_x:
  LD_X 0
  LD_Y 127
  DRW
  JMP frame_delay

rect_site11:
  JMP draw_scroller

rect_site12:
  JMP shape_sidebar_s

rect_site13:
  JMP shape_rect_next

rect_site14:
  JMP draw_dragon_art

rect_site15:
  JMP dragon_rect_next

str_site3:
  JMP draw_scroller

shape_sidebar_s:
  LD_A str_s
  STA [strptr]
  LD_A 3
  STA [str_x]
  LD_A 8
  STA [str_y]
  LD_A 2
  STA [str_sc]
  LD_A 15
  STA [str_col]
  LD_A 3
  STA [str_bg]
  LD_A 6
  STA [str_ret]
  JMP draw_string

str_site6:
  LD_A str_h
  STA [strptr]
  LD_A 3
  STA [str_x]
  LD_A 28
  STA [str_y]
  LD_A 2
  STA [str_sc]
  LD_A 15
  STA [str_col]
  LD_A 3
  STA [str_bg]
  LD_A 7
  STA [str_ret]
  JMP draw_string

str_site7:
  LD_A str_a
  STA [strptr]
  LD_A 3
  STA [str_x]
  LD_A 48
  STA [str_y]
  LD_A 2
  STA [str_sc]
  LD_A 15
  STA [str_col]
  LD_A 3
  STA [str_bg]
  LD_A 8
  STA [str_ret]
  JMP draw_string

str_site8:
  LD_A str_p
  STA [strptr]
  LD_A 3
  STA [str_x]
  LD_A 68
  STA [str_y]
  LD_A 2
  STA [str_sc]
  LD_A 15
  STA [str_col]
  LD_A 3
  STA [str_bg]
  LD_A 9
  STA [str_ret]
  JMP draw_string

str_site9:
  LD_A str_e
  STA [strptr]
  LD_A 3
  STA [str_x]
  LD_A 88
  STA [str_y]
  LD_A 2
  STA [str_sc]
  LD_A 15
  STA [str_col]
  LD_A 3
  STA [str_bg]
  LD_A 10
  STA [str_ret]
  JMP draw_string

str_site10:
  LD_A str_s
  STA [strptr]
  LD_A 3
  STA [str_x]
  LD_A 108
  STA [str_y]
  LD_A 2
  STA [str_sc]
  LD_A 15
  STA [str_col]
  LD_A 3
  STA [str_bg]
  LD_A 11
  STA [str_ret]
  JMP draw_string

str_site11:
  JMP draw_shapes_art

; =====================================================================
;  HYPNOTISM SCREEN
; =====================================================================
after_hypno_clear:
  LD_A str_spiral
  STA [strptr]
  LD_A 34
  STA [str_x]
  LD_A 8
  STA [str_y]
  LD_A 2
  STA [str_sc]
  LD_A 14
  STA [str_col]
  LD_A 1
  STA [str_bg]
  LD_A 5
  STA [str_ret]
  JMP draw_string

hypno_loop:
  LD_A [hyp_phase]
  LD_X 1
  ADD_A
  STA [hyp_phase]
  LD_X 32
  SUB_A
  JNZ hyp_phase_ok
  LD_A 0
  STA [hyp_phase]
hyp_phase_ok:
  LD_A [hyp_col]
  LD_X 1
  ADD_A
  STA [hyp_col]
  LD_X 16
  SUB_A
  JNZ hyp_col_ok
  LD_A 9
  STA [hyp_col]
hyp_col_ok:
  LD_A [hyp_col]
  STA [hyp_draw_colour]
  LD_A 2
  STA [hyp_ret]
  JMP draw_hypno_dots

hyp_erase_done:
  JMP hyp_draw_done

hyp_draw_done:
  JMP frame_delay

draw_hypno_dots:
  LD_A [hyp_phase]
  STA [hp_xrd0+1]
  STA [hp_yrd0+1]
hp_xrd0:
  LD_A [hyp_x_table]
  STA [hp_x0+1]
hp_yrd0:
  LD_A [hyp_y_table]
  STA [hp_y0+1]
  LD_A [hyp_draw_colour]
hp_x0:
  LD_X 0
hp_y0:
  LD_Y 0
  DRW

  LD_A [hyp_phase]
  LD_X 3
  ADD_A
  STA [hp_xrd1+1]
  STA [hp_yrd1+1]
hp_xrd1:
  LD_A [hyp_x_table]
  STA [hp_x1+1]
hp_yrd1:
  LD_A [hyp_y_table]
  STA [hp_y1+1]
  LD_A [hyp_draw_colour]
hp_x1:
  LD_X 0
hp_y1:
  LD_Y 0
  DRW

  LD_A [hyp_phase]
  LD_X 6
  ADD_A
  STA [hp_xrd2+1]
  STA [hp_yrd2+1]
hp_xrd2:
  LD_A [hyp_x_table]
  STA [hp_x2+1]
hp_yrd2:
  LD_A [hyp_y_table]
  STA [hp_y2+1]
  LD_A [hyp_draw_colour]
hp_x2:
  LD_X 0
hp_y2:
  LD_Y 0
  DRW

  LD_A [hyp_phase]
  LD_X 9
  ADD_A
  STA [hp_xrd3+1]
  STA [hp_yrd3+1]
hp_xrd3:
  LD_A [hyp_x_table]
  STA [hp_x3+1]
hp_yrd3:
  LD_A [hyp_y_table]
  STA [hp_y3+1]
  LD_A [hyp_draw_colour]
hp_x3:
  LD_X 0
hp_y3:
  LD_Y 0
  DRW

  LD_A [hyp_phase]
  LD_X 12
  ADD_A
  STA [hp_xrd4+1]
  STA [hp_yrd4+1]
hp_xrd4:
  LD_A [hyp_x_table]
  STA [hp_x4+1]
hp_yrd4:
  LD_A [hyp_y_table]
  STA [hp_y4+1]
  LD_A [hyp_draw_colour]
hp_x4:
  LD_X 0
hp_y4:
  LD_Y 0
  DRW

  LD_A [hyp_phase]
  LD_X 15
  ADD_A
  STA [hp_xrd5+1]
  STA [hp_yrd5+1]
hp_xrd5:
  LD_A [hyp_x_table]
  STA [hp_x5+1]
hp_yrd5:
  LD_A [hyp_y_table]
  STA [hp_y5+1]
  LD_A [hyp_draw_colour]
hp_x5:
  LD_X 0
hp_y5:
  LD_Y 0
  DRW

  LD_A [hyp_phase]
  LD_X 18
  ADD_A
  STA [hp_xrd6+1]
  STA [hp_yrd6+1]
hp_xrd6:
  LD_A [hyp_x_table]
  STA [hp_x6+1]
hp_yrd6:
  LD_A [hyp_y_table]
  STA [hp_y6+1]
  LD_A [hyp_draw_colour]
hp_x6:
  LD_X 0
hp_y6:
  LD_Y 0
  DRW

  LD_A [hyp_phase]
  LD_X 21
  ADD_A
  STA [hp_xrd7+1]
  STA [hp_yrd7+1]
hp_xrd7:
  LD_A [hyp_x_table]
  STA [hp_x7+1]
hp_yrd7:
  LD_A [hyp_y_table]
  STA [hp_y7+1]
  LD_A [hyp_draw_colour]
hp_x7:
  LD_X 0
hp_y7:
  LD_Y 0
  DRW

  LD_A [hyp_ret]
  LD_X 1
  SUB_A
  JNZ hyp_ret2
  JMP hyp_erase_done
hyp_ret2:
  JMP hyp_draw_done

draw_hypno_rings:
  LD_A 5
  LD_X 74
  LD_Y 72
  DRW
  LD_X 73
  LD_Y 68
  DRW
  LD_X 71
  LD_Y 65
  DRW
  LD_X 68
  LD_Y 63
  DRW
  LD_X 64
  LD_Y 62
  DRW
  LD_X 60
  LD_Y 63
  DRW
  LD_X 57
  LD_Y 65
  DRW
  LD_X 55
  LD_Y 68
  DRW
  LD_X 54
  LD_Y 72
  DRW
  LD_X 55
  LD_Y 76
  DRW
  LD_X 57
  LD_Y 79
  DRW
  LD_X 60
  LD_Y 81
  DRW
  LD_X 64
  LD_Y 82
  DRW
  LD_X 68
  LD_Y 81
  DRW
  LD_X 71
  LD_Y 79
  DRW
  LD_X 73
  LD_Y 76
  DRW

  LD_A 7
  LD_X 84
  LD_Y 72
  DRW
  LD_X 82
  LD_Y 64
  DRW
  LD_X 78
  LD_Y 58
  DRW
  LD_X 72
  LD_Y 54
  DRW
  LD_X 64
  LD_Y 52
  DRW
  LD_X 56
  LD_Y 54
  DRW
  LD_X 50
  LD_Y 58
  DRW
  LD_X 46
  LD_Y 64
  DRW
  LD_X 44
  LD_Y 72
  DRW
  LD_X 46
  LD_Y 80
  DRW
  LD_X 50
  LD_Y 86
  DRW
  LD_X 56
  LD_Y 90
  DRW
  LD_X 64
  LD_Y 92
  DRW
  LD_X 72
  LD_Y 90
  DRW
  LD_X 78
  LD_Y 86
  DRW
  LD_X 82
  LD_Y 80
  DRW

  LD_A 11
  LD_X 96
  LD_Y 72
  DRW
  LD_X 94
  LD_Y 60
  DRW
  LD_X 87
  LD_Y 49
  DRW
  LD_X 76
  LD_Y 42
  DRW
  LD_X 64
  LD_Y 40
  DRW
  LD_X 52
  LD_Y 42
  DRW
  LD_X 41
  LD_Y 49
  DRW
  LD_X 34
  LD_Y 60
  DRW
  LD_X 32
  LD_Y 72
  DRW
  LD_X 34
  LD_Y 84
  DRW
  LD_X 41
  LD_Y 95
  DRW
  LD_X 52
  LD_Y 102
  DRW
  LD_X 64
  LD_Y 104
  DRW
  LD_X 76
  LD_Y 102
  DRW
  LD_X 87
  LD_Y 95
  DRW
  LD_X 94
  LD_Y 84
  DRW

  LD_A 13
  LD_X 110
  LD_Y 72
  DRW
  LD_X 107
  LD_Y 54
  DRW
  LD_X 97
  LD_Y 39
  DRW
  LD_X 82
  LD_Y 29
  DRW
  LD_X 64
  LD_Y 26
  DRW
  LD_X 46
  LD_Y 29
  DRW
  LD_X 31
  LD_Y 39
  DRW
  LD_X 21
  LD_Y 54
  DRW
  LD_X 18
  LD_Y 72
  DRW
  LD_X 21
  LD_Y 90
  DRW
  LD_X 31
  LD_Y 105
  DRW
  LD_X 46
  LD_Y 115
  DRW
  LD_X 64
  LD_Y 118
  DRW
  LD_X 82
  LD_Y 115
  DRW
  LD_X 97
  LD_Y 105
  DRW
  LD_X 107
  LD_Y 90
  DRW
  JMP main_loop

; =====================================================================
;  SHAPES SCREEN
; =====================================================================
after_shapes_clear:
  LD_A 0
  STA [rect_x]
  STA [rect_y]
  LD_A 16
  STA [rect_w]
  LD_A 128
  STA [rect_h]
  LD_A 3
  STA [rect_color]
  LD_A 12
  STA [rect_ret]
  JMP draw_rect

draw_shapes_art:
  LD_A 48
  STA [tri_lx+1]
  LD_A 24
  STA [tri_ly+1]
  LD_A 20
  STA [shape_cnt]
tri_left_loop:
  LD_A 15
tri_lx:
  LD_X 0
tri_ly:
  LD_Y 0
  DRW
  LD_A [tri_lx+1]
  LD_X 1
  SUB_A
  STA [tri_lx+1]
  LD_A [tri_ly+1]
  LD_X 2
  ADD_A
  STA [tri_ly+1]
  LD_A [shape_cnt]
  LD_X 1
  SUB_A
  STA [shape_cnt]
  JNZ tri_left_loop

  LD_A 48
  STA [tri_rx+1]
  LD_A 24
  STA [tri_ry+1]
  LD_A 20
  STA [shape_cnt]
tri_right_loop:
  LD_A 15
tri_rx:
  LD_X 0
tri_ry:
  LD_Y 0
  DRW
  LD_A [tri_rx+1]
  LD_X 1
  ADD_A
  STA [tri_rx+1]
  LD_A [tri_ry+1]
  LD_X 2
  ADD_A
  STA [tri_ry+1]
  LD_A [shape_cnt]
  LD_X 1
  SUB_A
  STA [shape_cnt]
  JNZ tri_right_loop

  LD_A 29
  STA [tri_bx+1]
  LD_A 40
  STA [shape_cnt]
tri_base_loop:
  LD_A 15
tri_bx:
  LD_X 0
  LD_Y 62
  DRW
  LD_A [tri_bx+1]
  LD_X 1
  ADD_A
  STA [tri_bx+1]
  LD_A [shape_cnt]
  LD_X 1
  SUB_A
  STA [shape_cnt]
  JNZ tri_base_loop

  LD_A 15
  LD_X 74
  LD_Y 92
  DRW
  LD_X 73
  LD_Y 96
  DRW
  LD_X 72
  LD_Y 100
  DRW
  LD_X 69
  LD_Y 103
  DRW
  LD_X 66
  LD_Y 106
  DRW
  LD_X 62
  LD_Y 107
  DRW
  LD_X 58
  LD_Y 108
  DRW
  LD_X 54
  LD_Y 107
  DRW
  LD_X 50
  LD_Y 106
  DRW
  LD_X 47
  LD_Y 103
  DRW
  LD_X 44
  LD_Y 100
  DRW
  LD_X 43
  LD_Y 96
  DRW
  LD_X 42
  LD_Y 92
  DRW
  LD_X 43
  LD_Y 88
  DRW
  LD_X 44
  LD_Y 84
  DRW
  LD_X 47
  LD_Y 81
  DRW
  LD_X 50
  LD_Y 78
  DRW
  LD_X 54
  LD_Y 77
  DRW
  LD_X 58
  LD_Y 76
  DRW
  LD_X 62
  LD_Y 77
  DRW
  LD_X 66
  LD_Y 78
  DRW
  LD_X 69
  LD_Y 81
  DRW
  LD_X 72
  LD_Y 84
  DRW
  LD_X 73
  LD_Y 88
  DRW

  LD_A 91
  STA [sq_hx0+1]
  STA [sq_hx1+1]
  LD_A 27
  STA [shape_cnt]
sq_h_loop:
  LD_A 15
sq_hx0:
  LD_X 0
  LD_Y 31
  DRW
  LD_A 15
sq_hx1:
  LD_X 0
  LD_Y 59
  DRW
  LD_A [sq_hx0+1]
  LD_X 1
  ADD_A
  STA [sq_hx0+1]
  STA [sq_hx1+1]
  LD_A [shape_cnt]
  LD_X 1
  SUB_A
  STA [shape_cnt]
  JNZ sq_h_loop

  LD_A 32
  STA [sq_vy0+1]
  STA [sq_vy1+1]
  LD_A 27
  STA [shape_cnt]
sq_v_loop:
  LD_A 15
  LD_X 91
sq_vy0:
  LD_Y 0
  DRW
  LD_A 15
  LD_X 117
sq_vy1:
  LD_Y 0
  DRW
  LD_A [sq_vy0+1]
  LD_X 1
  ADD_A
  STA [sq_vy0+1]
  STA [sq_vy1+1]
  LD_A [shape_cnt]
  LD_X 1
  SUB_A
  STA [shape_cnt]
  JNZ sq_v_loop

  LD_A 0
  STA [shape_ridx]
  JMP shape_rect_draw

shape_rect_draw:
  LD_A [shape_ridx]
  LD_X $40
  ADD_A
  STA [shape_rxrd+1]
  STA [shape_ryrd+1]
  STA [shape_rwrd+1]
  LD_A [shape_ridx]
  LD_X $60
  ADD_A
  STA [shape_rhrd+1]
  LD_A [shape_ridx]
  LD_X $80
  ADD_A
  STA [shape_rcrd+1]
shape_rxrd:
  LD_A [shape_rx_table]
  STA [rect_x]
shape_ryrd:
  LD_A [shape_ry_table]
  STA [rect_y]
shape_rwrd:
  LD_A [shape_rw_table]
  STA [rect_w]
shape_rhrd:
  LD_A [shape_rh_table]
  STA [rect_h]
shape_rcrd:
  LD_A [shape_rc_table]
  STA [rect_color]
  LD_A 13
  STA [rect_ret]
  JMP draw_rect

shape_rect_next:
  LD_A [shape_ridx]
  LD_X 1
  ADD_A
  STA [shape_ridx]
  LD_X 17
  SUB_A
  JNZ shape_rect_draw
  JMP main_loop

shapes_loop:
  JMP frame_delay

; =====================================================================
;  OSCILLOSCOPE SCREEN
; =====================================================================
after_scope_clear:
  LD_A 0
  STA [scope_phase]
  LD_A 10
  STA [scope_col]
  LD_A 16
  STA [scope_hx0+1]
  STA [scope_hx1+1]
  STA [scope_hx2+1]
  LD_A 112
  STA [shape_cnt]
scope_h_loop:
  LD_A 3
scope_hx0:
  LD_X 0
  LD_Y 32
  DRW
  LD_A 3
scope_hx1:
  LD_X 0
  LD_Y 64
  DRW
  LD_A 3
scope_hx2:
  LD_X 0
  LD_Y 96
  DRW
  LD_A [scope_hx0+1]
  LD_X 1
  ADD_A
  STA [scope_hx0+1]
  STA [scope_hx1+1]
  STA [scope_hx2+1]
  LD_A [shape_cnt]
  LD_X 1
  SUB_A
  STA [shape_cnt]
  JNZ scope_h_loop

  LD_A 16
  STA [scope_vy0+1]
  STA [scope_vy1+1]
  STA [scope_vy2+1]
  LD_A 104
  STA [shape_cnt]
scope_v_loop:
  LD_A 3
  LD_X 32
scope_vy0:
  LD_Y 0
  DRW
  LD_A 3
  LD_X 64
scope_vy1:
  LD_Y 0
  DRW
  LD_A 3
  LD_X 96
scope_vy2:
  LD_Y 0
  DRW
  LD_A [scope_vy0+1]
  LD_X 1
  ADD_A
  STA [scope_vy0+1]
  STA [scope_vy1+1]
  STA [scope_vy2+1]
  LD_A [shape_cnt]
  LD_X 1
  SUB_A
  STA [shape_cnt]
  JNZ scope_v_loop
  JMP main_loop

scope_loop:
  LD_A [scope_phase]
  LD_X 1
  ADD_A
  STA [scope_phase]
  LD_X 32
  SUB_A
  JNZ scope_phase_ok
  LD_A 0
  STA [scope_phase]
scope_phase_ok:
  LD_A [scope_col]
  LD_X 1
  ADD_A
  STA [scope_col]
  LD_X 16
  SUB_A
  JNZ scope_col_ok
  LD_A 10
  STA [scope_col]
scope_col_ok:
  LD_A [scope_col]
  STA [scope_draw_colour]
  JMP draw_scope_dots

draw_scope_dots:
  LD_A [scope_phase]
  LD_X $80
  ADD_A
  STA [sc_xrd0+1]
  STA [sc_yrd0+1]
sc_xrd0:
  LD_A [scope_x_table]
  STA [sc_x0+1]
sc_yrd0:
  LD_A [scope_y_table]
  STA [sc_y0+1]
  LD_A [scope_draw_colour]
sc_x0:
  LD_X 0
sc_y0:
  LD_Y 0
  DRW

  LD_A [scope_phase]
  LD_X 4
  ADD_A
  LD_X $80
  ADD_A
  STA [sc_xrd1+1]
  STA [sc_yrd1+1]
sc_xrd1:
  LD_A [scope_x_table]
  STA [sc_x1+1]
sc_yrd1:
  LD_A [scope_y_table]
  STA [sc_y1+1]
  LD_A [scope_draw_colour]
sc_x1:
  LD_X 0
sc_y1:
  LD_Y 0
  DRW

  LD_A [scope_phase]
  LD_X 8
  ADD_A
  LD_X $80
  ADD_A
  STA [sc_xrd2+1]
  STA [sc_yrd2+1]
sc_xrd2:
  LD_A [scope_x_table]
  STA [sc_x2+1]
sc_yrd2:
  LD_A [scope_y_table]
  STA [sc_y2+1]
  LD_A [scope_draw_colour]
sc_x2:
  LD_X 0
sc_y2:
  LD_Y 0
  DRW

  LD_A [scope_phase]
  LD_X 12
  ADD_A
  LD_X $80
  ADD_A
  STA [sc_xrd3+1]
  STA [sc_yrd3+1]
sc_xrd3:
  LD_A [scope_x_table]
  STA [sc_x3+1]
sc_yrd3:
  LD_A [scope_y_table]
  STA [sc_y3+1]
  LD_A [scope_draw_colour]
sc_x3:
  LD_X 0
sc_y3:
  LD_Y 0
  DRW

  LD_A [scope_phase]
  LD_X 16
  ADD_A
  LD_X $80
  ADD_A
  STA [sc_xrd4+1]
  STA [sc_yrd4+1]
sc_xrd4:
  LD_A [scope_x_table]
  STA [sc_x4+1]
sc_yrd4:
  LD_A [scope_y_table]
  STA [sc_y4+1]
  LD_A [scope_draw_colour]
sc_x4:
  LD_X 0
sc_y4:
  LD_Y 0
  DRW

  LD_A [scope_phase]
  LD_X 20
  ADD_A
  LD_X $80
  ADD_A
  STA [sc_xrd5+1]
  STA [sc_yrd5+1]
sc_xrd5:
  LD_A [scope_x_table]
  STA [sc_x5+1]
sc_yrd5:
  LD_A [scope_y_table]
  STA [sc_y5+1]
  LD_A [scope_draw_colour]
sc_x5:
  LD_X 0
sc_y5:
  LD_Y 0
  DRW

  LD_A [scope_phase]
  LD_X 24
  ADD_A
  LD_X $80
  ADD_A
  STA [sc_xrd6+1]
  STA [sc_yrd6+1]
sc_xrd6:
  LD_A [scope_x_table]
  STA [sc_x6+1]
sc_yrd6:
  LD_A [scope_y_table]
  STA [sc_y6+1]
  LD_A [scope_draw_colour]
sc_x6:
  LD_X 0
sc_y6:
  LD_Y 0
  DRW

  LD_A [scope_phase]
  LD_X 28
  ADD_A
  LD_X $80
  ADD_A
  STA [sc_xrd7+1]
  STA [sc_yrd7+1]
sc_xrd7:
  LD_A [scope_x_table]
  STA [sc_x7+1]
sc_yrd7:
  LD_A [scope_y_table]
  STA [sc_y7+1]
  LD_A [scope_draw_colour]
sc_x7:
  LD_X 0
sc_y7:
  LD_Y 0
  DRW
  JMP frame_delay

; =====================================================================
;  DRAGON SCREEN
; =====================================================================
after_dragon_clear:
  JMP draw_dragon_art

draw_dragon_art:
  LD_A 0
  STA [dragon_ridx]
  JMP dragon_rect_draw

dragon_rect_draw:
  LD_A [dragon_ridx]
  LD_X $A0
  ADD_A
  STA [dragon_rxrd+1]
  LD_A [dragon_ridx]
  LD_X $B0
  ADD_A
  STA [dragon_ryrd+1]
  LD_A [dragon_ridx]
  LD_X $C0
  ADD_A
  STA [dragon_rwrd+1]
  LD_A [dragon_ridx]
  LD_X $D0
  ADD_A
  STA [dragon_rhrd+1]
  LD_A [dragon_ridx]
  LD_X $E0
  ADD_A
  STA [dragon_rcrd+1]
dragon_rxrd:
  LD_A [dragon_rx_table]
  STA [rect_x]
dragon_ryrd:
  LD_A [dragon_ry_table]
  STA [rect_y]
dragon_rwrd:
  LD_A [dragon_rw_table]
  STA [rect_w]
dragon_rhrd:
  LD_A [dragon_rh_table]
  STA [rect_h]
dragon_rcrd:
  LD_A [dragon_rc_table]
  STA [rect_color]
  LD_A 15
  STA [rect_ret]
  JMP draw_rect

dragon_rect_next:
  LD_A [dragon_ridx]
  LD_X 1
  ADD_A
  STA [dragon_ridx]
  LD_X 16
  SUB_A
  JNZ dragon_rect_draw
  JMP main_loop

dragon_loop:
  LD_A 15
  LD_X 94
  LD_Y 47
  DRW
  LD_A [title_col]
  LD_X 108
  LD_Y 49
  DRW
  JMP frame_delay

; =====================================================================
;  SHARED DRAWING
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
  LD_A [clear_ret]
  LD_X 1
  SUB_A
  JNZ fv_ret2
  JMP after_clear
fv_ret2:
  LD_A [clear_ret]
  LD_X 2
  SUB_A
  JNZ fv_ret3
  JMP after_hypno_clear
fv_ret3:
  LD_A [clear_ret]
  LD_X 3
  SUB_A
  JNZ fv_ret4
  JMP after_shapes_clear
fv_ret4:
  LD_A [clear_ret]
  LD_X 4
  SUB_A
  JNZ fv_ret5
  JMP after_scope_clear
fv_ret5:
  JMP after_dragon_clear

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
  LD_A [rect_ret]
  LD_X 4
  SUB_A
  JNZ dr_r5
  JMP rect_site4
dr_r5:
  LD_A [rect_ret]
  LD_X 5
  SUB_A
  JNZ dr_r6
  JMP rect_site5
dr_r6:
  LD_A [rect_ret]
  LD_X 6
  SUB_A
  JNZ dr_r7
  JMP rect_site6
dr_r7:
  LD_A [rect_ret]
  LD_X 7
  SUB_A
  JNZ dr_r8
  JMP rect_site7
dr_r8:
  LD_A [rect_ret]
  LD_X 8
  SUB_A
  JNZ dr_r9
  JMP rect_site8
dr_r9:
  LD_A [rect_ret]
  LD_X 9
  SUB_A
  JNZ dr_r10
  JMP rect_site9
dr_r10:
  LD_A [rect_ret]
  LD_X 10
  SUB_A
  JNZ dr_r11
  JMP rect_site10
dr_r11:
  LD_A [rect_ret]
  LD_X 11
  SUB_A
  JNZ dr_r12
  JMP rect_site11
dr_r12:
  LD_A [rect_ret]
  LD_X 12
  SUB_A
  JNZ dr_r13
  JMP rect_site12
dr_r13:
  LD_A [rect_ret]
  LD_X 13
  SUB_A
  JNZ dr_r14
  JMP rect_site13
dr_r14:
  LD_A [rect_ret]
  LD_X 14
  SUB_A
  JNZ dr_r15
  JMP rect_site14
dr_r15:
  JMP rect_site15

draw_string:
  LD_A [str_x]
  STA [str_cx]
ds_loop:
  LD_A [strptr]
  STA [ds_rd+1]
ds_rd:
  LD_A [$1FA0]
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
  LD_A [str_ret]
  LD_X 3
  SUB_A
  JNZ ds_r4
  JMP str_site3
ds_r4:
  LD_A [str_ret]
  LD_X 4
  SUB_A
  JNZ ds_r5
  JMP str_site4
ds_r5:
  LD_A [str_ret]
  LD_X 5
  SUB_A
  JNZ ds_r6
  JMP str_site5
ds_r6:
  LD_A [str_ret]
  LD_X 6
  SUB_A
  JNZ ds_r7
  JMP str_site6
ds_r7:
  LD_A [str_ret]
  LD_X 7
  SUB_A
  JNZ ds_r8
  JMP str_site7
ds_r8:
  LD_A [str_ret]
  LD_X 8
  SUB_A
  JNZ ds_r9
  JMP str_site8
ds_r9:
  LD_A [str_ret]
  LD_X 9
  SUB_A
  JNZ ds_r10
  JMP str_site9
ds_r10:
  LD_A [str_ret]
  LD_X 10
  SUB_A
  JNZ ds_r11
  JMP str_site10
ds_r11:
  JMP str_site11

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
  LD_A [g_sc]
  STA [f_sz]
  JMP fill_blk

fill_back:
  LD_A [g_sc]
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
  LD_A [g_sc]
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
  LD_A 64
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
;  FONT SUPPORT
; =====================================================================
ORG $1B00
hyp_x_table:
  DB 66,67,65,61,56,55,58,66
  DB 75,80,77,67,54,43,42,51
  DB 69,86,94,88,70,47,30,29
  DB 44,71,96,108,99,72,40,17
  DB 66,67,65,61,56,55,58,66
  DB 75,80,77,67,54,43,42,51
  DB 69,86,94,88,70,47,30,29
  DB 44,71,96,108,99,72,40,17

ORG $1B40
shape_rx_table:
  DB 45,43,41,39,37,35,33,31,53,49,46,45,45,46,49,53,94

ORG $1B80
scope_x_table:
  DB 64,73,81,89,96,101,106,108,109,108,106,101,96,89,81,73
  DB 64,55,47,39,32,27,22,20,19,20,22,27,32,39,47,55
  DB 64,73,81,89,96,101,106,108,109,108,106,101,96,89,81,73
  DB 64,55,47,39,32,27,22,20,19,20,22,27,32,39,47,55

; Keep the Y table page-aligned. The hypno plotter patches only the low
; byte of each read operand, so this must start at xx00 rather than xx40.
ORG $1C00
hyp_y_table:
  DB 72,70,67,66,69,75,82,85
  DB 81,72,61,53,54,64,80,94
  DB 98,90,72,52,40,42,60,85
  DB 106,112,99,72,43,26,30,55
  DB 72,70,67,66,69,75,82,85
  DB 81,72,61,53,54,64,80,94
  DB 98,90,72,52,40,42,60,85
  DB 106,112,99,72,43,26,30,55

ORG $1C40
shape_ry_table:
  DB 30,34,38,42,46,50,54,58,80,82,85,88,92,96,99,102,34

ORG $1C80
scope_y_table:
  DB 85,92,94,92,85,75,64,53,43,36,34,36,43,53,64,75
  DB 85,92,94,92,85,75,64,53,43,36,34,36,43,53,64,75
  DB 85,92,94,92,85,75,64,53,43,36,34,36,43,53,64,75
  DB 85,92,94,92,85,75,64,53,43,36,34,36,43,53,64,75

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

ORG $1D40
shape_rw_table:
  DB 6,10,14,18,22,26,30,34,10,18,24,26,26,24,18,10,21

ORG $1D60
shape_rh_table:
  DB 2,2,2,2,2,2,2,2,2,3,3,4,4,3,3,2,21

ORG $1D80
shape_rc_table:
  DB 10,10,10,10,10,10,10,10,11,11,11,11,11,11,11,11,12

ORG $1DA0
dragon_rx_table:
  DB 0,38,46,74,82,98,48,58,70,22,16,12,47,67,93,102

ORG $1DB0
dragon_ry_table:
  DB 64,62,54,52,44,52,37,28,39,56,52,48,76,76,47,49

ORG $1DC0
dragon_rw_table:
  DB 128,40,28,8,19,8,10,12,10,18,8,6,6,6,2,10

ORG $1DD0
dragon_rh_table:
  DB 64,14,8,18,12,6,21,30,18,5,4,4,14,14,2,2

ORG $1DE0
dragon_rc_table:
  DB 11,1,1,1,1,1,1,1,1,1,1,1,1,1,15,12

; =====================================================================
;  VARIABLES
; =====================================================================
ORG $1E00
title_col:  DB 0
scene_mode: DB 0
switch_count: DB 0
clear_ret:  DB 0
bar_c0:     DB 0
bar_c1:     DB 0
bar_c2:     DB 0
bar_c3:     DB 0
bar_c4:     DB 0
bar_c5:     DB 0
temp_col:   DB 0
scroll_x:   DB 0
beam_x:     DB 0
hyp_phase:  DB 0
hyp_col:    DB 0
hyp_draw_colour: DB 0
hyp_ret:    DB 0
scope_phase: DB 0
scope_col:  DB 0
scope_draw_colour: DB 0
shape_ridx: DB 0
shape_cnt:  DB 0
dragon_ridx: DB 0
vram_byte:  DB 0

rect_x:     DB 0
rect_y:     DB 0
rect_w:     DB 0
rect_h:     DB 0
rect_color: DB 0
rect_ret:   DB 0
dr_wcnt:    DB 0
dr_hcnt:    DB 0

strptr:     DB 0
str_x:      DB 0
str_y:      DB 0
str_sc:     DB 0
str_col:    DB 0
str_bg:     DB 0
str_ret:    DB 0
str_cx:     DB 0
ds_char:    DB 0
ds_adv:     DB 0
ds_mc:      DB 0

g_idx:      DB 0
g_x:        DB 0
g_y:        DB 0
g_sc:       DB 0
g_col:      DB 0
g_bg:       DB 0
gl_base:    DB 0
gl_mc:      DB 0
gl_py:      DB 0
gl_px:      DB 0
gl_rows:    DB 0
gl_mask:    DB 0
gl_col:     DB 0
gl_maskoff: DB 0

f_x:        DB 0
f_y:        DB 0
f_sz:       DB 0
f_c:        DB 0
fb_rows:    DB 0
fb_cols:    DB 0
fb_cx:      DB 0
fb_cy:      DB 0

delay_o:    DB 0
delay_i:    DB 0

; =====================================================================
;  4x5 FONT AS ROW MASKS, GLYPHS 0-31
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
  DB %0000,%0000,%1110,%0000,%0000 ; -

; =====================================================================
;  STRINGS, GLYPH INDICES, 254 = SPACE, 255 = END
; =====================================================================
ORG $1FA0
str_title:  DB 13,25,10,16,23,22,26,12,14,22,14,255
str_scroll: DB 22,23,254,26,23,28,22,13,254,24,28,25,14,254,24,18,30,14,20,26,255
str_spiral: DB 26,24,18,25,10,20,255
str_s:      DB 26,255
str_h:      DB 17,255
str_a:      DB 10,255
str_p:      DB 24,255
str_e:      DB 14,255
