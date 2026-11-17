#===============================================================================
#  Common Animation: MEGAEVOLUTION (Custom Sprite Scale + Perfected Timings)
#===============================================================================
EliteBattle.defineCommonAnimation(:MEGAEVOLUTION2) do
  #-----------------------------------------------------------------------------
  # Configuration: Set your custom sprite scale multiplier here (e.g., 1.0 = normal, 1.2 = 20% larger, 0.8 = 20% smaller)
  #-----------------------------------------------------------------------------
  CUSTOM_SCALE = 2.0

  #-----------------------------------------------------------------------------
  # Step 1: Hide UI Databoxes and Battle Sprites Silently
  #-----------------------------------------------------------------------------
  isVisible = []
  @battlers.each_with_index do |b, i|
    isVisible.push(false)
    next if !b
    isVisible[i] = @sprites["dataBox_#{i}"].visible
    @sprites["dataBox_#{i}"].visible = false
    @sprites["pokemon_#{i}"].visible = false if @sprites["pokemon_#{i}"].respond_to?(:visible=)
  end
  @scene.clearMessageWindow

  pokemon = @battlers[@targetIndex]
  is_player_side = (@targetIndex % 2 == 0)
  cx = Graphics.width / 2
  cy = Graphics.height / 2

  # Create an isolated top-level cinematic viewport layer
  cinematic_viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
  cinematic_viewport.z = 99999
  fp = {}

  # Helper method to resolve EBDX front static bitmap
  get_ebdx_front_bitmap = lambda do |pkmn, is_mega|
    sname = pkmn.species.to_s
    
    if is_mega
      form_name = ""
      if pkmn.respond_to?(:mega_form)
        form_name = "_#{pkmn.mega_form[1]}" rescue "_1"
      else
        form_name = "_1"
      end
      sname_mega = sname + form_name
      paths = [
        sprintf("Graphics/EBDX/Battlers/Front/%s", sname_mega),
        sprintf("Graphics/Battlers/Front/%s", sname_mega),
        sprintf("Graphics/EBDX/Battlers/%s", sname_mega),
        sprintf("Graphics/Battlers/%s", sname_mega)
      ]
      for path in paths
        resolved = pbResolveBitmap(path)
        return AnimatedBitmap.new(path).bitmap if resolved rescue nil
      end
    end
    
    sname_base = pkmn.species.to_s
    paths = [
      sprintf("Graphics/EBDX/Battlers/Front/%s", sname_base),
      sprintf("Graphics/Battlers/Front/%s", sname_base),
      sprintf("Graphics/EBDX/Battlers/%s", sname_base),
      sprintf("Graphics/Battlers/Front/%s", sname_base)
    ]
    for path in paths
      resolved = pbResolveBitmap(path)
      return AnimatedBitmap.new(path).bitmap if resolved rescue nil
    end
    
    return @targetSprite.getBitmap(pkmn, false) rescue Bitmap.new(128, 128)
  end

  #-----------------------------------------------------------------------------
  # Step 2: Preload All 46 Animation Frames & Robustly Resolve Impact/Symbol Images
  #-----------------------------------------------------------------------------
  animation_bitmaps = []
  for f in 1..46
    fname = sprintf("Megaevolution/%02d", f)
    bmp = RPG::Cache.picture(fname) rescue nil
    animation_bitmaps.push(bmp) if bmp
  end

  impact_bitmap = nil
  impact_paths = [
    "Graphics/Pictures/impact",
    "Graphics/Pictures/Megaevolution/impact",
    "Graphics/EBDX/Pictures/impact"
  ]
  for path in impact_paths
    resolved = pbResolveBitmap(path)
    if resolved
      impact_bitmap = AnimatedBitmap.new(path).bitmap rescue nil
      break if impact_bitmap
    end
  end
  if !impact_bitmap
    impact_bitmap = RPG::Cache.picture("impact") rescue nil
  end

  symbol_bitmap = nil
  symbol_paths = [
    "Graphics/Pictures/mega symbol",
    "Graphics/Pictures/mega_symbol",
    "Graphics/Pictures/Megaevolution/mega symbol"
  ]
  for path in symbol_paths
    resolved = pbResolveBitmap(path)
    if resolved
      symbol_bitmap = AnimatedBitmap.new(path).bitmap rescue nil
      break if symbol_bitmap
    end
  end
  if !symbol_bitmap
    symbol_bitmap = RPG::Cache.picture("mega symbol") rescue nil
  end

  #-----------------------------------------------------------------------------
  # Step 3: Initialize Layers (Black Base, Custom Image BG, Sprites, Animation)
  #-----------------------------------------------------------------------------
  fp["black_bg"] = Sprite.new(cinematic_viewport)
  fp["black_bg"].bitmap = Bitmap.new(Graphics.width, Graphics.height)
  fp["black_bg"].bitmap.fill_rect(0, 0, Graphics.width, Graphics.height, Color.new(0, 0, 0))
  fp["black_bg"].z = 1
  fp["black_bg"].opacity = 255

  fp["bg_sprite"] = Sprite.new(cinematic_viewport)
  fp["bg_sprite"].bitmap = RPG::Cache.picture("megabg") rescue Bitmap.new(Graphics.width, Graphics.height)
  fp["bg_sprite"].z = 2
  fp["bg_sprite"].opacity = 0

  sheet_bitmap = get_ebdx_front_bitmap.call(pokemon, false)
  sheet_width = sheet_bitmap ? sheet_bitmap.width : 128
  sheet_height = sheet_bitmap ? sheet_bitmap.height : 128
  num_sheet_frames = (sheet_width > sheet_height * 2) ? (sheet_width / sheet_height).to_i : 1
  num_sheet_frames = 4 if num_sheet_frames < 1
  frame_w = sheet_width / num_sheet_frames

  fp["mega_sprite"] = Sprite.new(cinematic_viewport)
  fp["mega_sprite"].z = 10
  fp["mega_sprite"].bitmap = Bitmap.new(frame_w, sheet_height)
  
  if sheet_bitmap
    fp["mega_sprite"].bitmap.blt(0, 0, sheet_bitmap, Rect.new(0, 0, frame_w, sheet_height))
  end
  fp["mega_sprite"].opacity = 0

  fp["mega_sprite"].ox = frame_w / 2
  fp["mega_sprite"].oy = sheet_height / 2
  fp["mega_sprite"].x = cx
  fp["mega_sprite"].y = cy
  # Apply CUSTOM_SCALE here
  fp["mega_sprite"].zoom_x = CUSTOM_SCALE
  fp["mega_sprite"].zoom_y = CUSTOM_SCALE

  fp["anim_frame"] = Sprite.new(cinematic_viewport)
  fp["anim_frame"].z = fp["mega_sprite"].z + 20
  if animation_bitmaps.length > 0
    fp["anim_frame"].bitmap = animation_bitmaps[0]
    fp["anim_frame"].ox = fp["anim_frame"].bitmap.width / 2
    fp["anim_frame"].oy = fp["anim_frame"].bitmap.height / 2
    fp["anim_frame"].x = cx
    fp["anim_frame"].y = cy - 16
  end
  fp["anim_frame"].opacity = 0

  for i in 0...12
    fp["mega_sprite"].opacity += 21
    fp["anim_frame"].opacity += 21
    @scene.wait(1, true)
  end
  fp["mega_sprite"].opacity = 255
  fp["anim_frame"].opacity = 255

  #-----------------------------------------------------------------------------
  # Step 4: Play 46-Frame Sequence & Animate Sliced Sprite Frames (128 ticks)
  #-----------------------------------------------------------------------------
  pbSEPlay("DX Action") rescue nil

  total_frames = animation_bitmaps.length
  animation_duration = 164

  for i in 0...animation_duration
    if i < 80
      fp["bg_sprite"].opacity = [255, fp["bg_sprite"].opacity + 3.2].min
    else
      fp["bg_sprite"].opacity = 255
    end

    if sheet_bitmap && num_sheet_frames > 1
      current_s_frame = (i / 6) % num_sheet_frames
      fp["mega_sprite"].bitmap.clear
      fp["mega_sprite"].bitmap.blt(0, 0, sheet_bitmap, Rect.new(current_s_frame * frame_w, 0, frame_w, sheet_height))
    end

    if total_frames > 0
      current_frame_index = (i * total_frames / animation_duration).floor
      current_frame_index = total_frames - 1 if current_frame_index >= total_frames
      
      fp["anim_frame"].bitmap = animation_bitmaps[current_frame_index]
      if fp["anim_frame"].bitmap
        fp["anim_frame"].ox = fp["anim_frame"].bitmap.width / 2
        fp["anim_frame"].oy = fp["anim_frame"].bitmap.height / 2
        fp["anim_frame"].x = cx
        fp["anim_frame"].y = cy - 16
      end
    end

    if i == 82
      pokemon.makeMega if pokemon.respond_to?(:makeMega)
      
      sheet_bitmap = get_ebdx_front_bitmap.call(pokemon, true)
      sheet_width = sheet_bitmap ? sheet_bitmap.width : 128
      sheet_height = sheet_bitmap ? sheet_bitmap.height : 128
      num_sheet_frames = (sheet_width > sheet_height * 2) ? (sheet_width / sheet_height).to_i : 1
      num_sheet_frames = 4 if num_sheet_frames < 1
      frame_w = sheet_width / num_sheet_frames
      
      fp["mega_sprite"].bitmap.dispose if fp["mega_sprite"].bitmap
      fp["mega_sprite"].bitmap = Bitmap.new(frame_w, sheet_height)
      if sheet_bitmap
        fp["mega_sprite"].bitmap.blt(0, 0, sheet_bitmap, Rect.new(0, 0, frame_w, sheet_height))
      end
      
      fp["mega_sprite"].ox = frame_w / 2
      fp["mega_sprite"].oy = sheet_height / 2
      fp["mega_sprite"].x = cx
      fp["mega_sprite"].y = cy
      fp["mega_sprite"].zoom_x = CUSTOM_SCALE
      fp["mega_sprite"].zoom_y = CUSTOM_SCALE
      
      @targetSprite.setPokemonBitmap(pokemon, is_player_side)
      
      pbSEPlay("Anim/Powerup", 80) rescue nil
    end

    @scene.wait(1, true)
  end

  playBattlerCry(pokemon) rescue nil

  if fp["anim_frame"]
    fp["anim_frame"].dispose
    fp.delete("anim_frame")
  end

  #-----------------------------------------------------------------------------
  # Step 5: 4.5s Impact, 4.5s Sparkles & Mega Symbol (Starts at 1s, Lasts 3.5s)
  #-----------------------------------------------------------------------------
  if impact_bitmap
    fp["impact_sprite"] = Sprite.new(cinematic_viewport)
    fp["impact_sprite"].bitmap = impact_bitmap
    fp["impact_sprite"].ox = impact_bitmap.width / 2
    fp["impact_sprite"].oy = impact_bitmap.height / 2
    fp["impact_sprite"].x = cx
    fp["impact_sprite"].y = cy
    fp["impact_sprite"].z = 999998
    fp["impact_sprite"].opacity = 255
    fp["impact_sprite"].zoom_x = 1.0
    fp["impact_sprite"].zoom_y = 1.0
  end

  sparkle_bitmap = Bitmap.new(Graphics.width, Graphics.height)
  fp["sparkles_sprite"] = Sprite.new(cinematic_viewport)
  fp["sparkles_sprite"].bitmap = sparkle_bitmap
  fp["sparkles_sprite"].x = 0
  fp["sparkles_sprite"].y = 0
  fp["sparkles_sprite"].z = 999999
  fp["sparkles_sprite"].opacity = 255

  num_sparkles = 60
  sparkle_particles = []
  num_sparkles.times do
    sparkle_particles.push({
      :x          => rand(700) - 350,
      :y          => rand(400) - 200,
      :vx         => (rand(10) - 5) * 0.05,
      :vy         => -0.3 - rand(20) * 0.02,
      :size       => 8 + rand(12),
      :life       => rand(70) + 30,
      :max_life   => 70 + rand(50),
      :alpha_mult => 0.6 + rand(40) * 0.01,
      :pulse_seed => rand(100)
    })
  end

  target_symbol_y = 64 + ((symbol_bitmap ? symbol_bitmap.height : 64) / 2) rescue 96

  if symbol_bitmap
    fp["mega_symbol"] = Sprite.new(cinematic_viewport)
    fp["mega_symbol"].bitmap = symbol_bitmap
    fp["mega_symbol"].ox = symbol_bitmap.width / 2
    fp["mega_symbol"].oy = symbol_bitmap.height / 2
    fp["mega_symbol"].x = cx
    fp["mega_symbol"].y = target_symbol_y + 30
    fp["mega_symbol"].z = 1000000
    fp["mega_symbol"].opacity = 0
    fp["mega_symbol"].zoom_x = 0.0
    fp["mega_symbol"].zoom_y = 0.0
  end

  pbSEPlay("Anim/Explosion1", 90) rescue nil

  # Total appreciation phase = 220 frames (~5.5 seconds)
  total_sync_frames = 220

  for i in 0...total_sync_frames
    if sheet_bitmap && num_sheet_frames > 1
      current_s_frame = (i / 6) % num_sheet_frames
      fp["mega_sprite"].bitmap.clear
      fp["mega_sprite"].bitmap.blt(0, 0, sheet_bitmap, Rect.new(current_s_frame * frame_w, 0, frame_w, sheet_height))
    end

    # 1. Impact Animation: Runs for 4.5 seconds (180 frames) starting instantly
    if i < 180 && fp["impact_sprite"]
      current_scale = 1.0 + (i.to_f / 180.0) * 1.2
      fp["impact_sprite"].zoom_x = current_scale
      fp["impact_sprite"].zoom_y = current_scale

      if i >= 90
        fade_progress = (i - 90).to_f / 90.0
        fp["impact_sprite"].opacity = (255 * (1.0 - fade_progress)).to_int
      end
    elsif i == 180 && fp["impact_sprite"]
      fp["impact_sprite"].dispose
      fp.delete("impact_sprite")
    end

    # 2. Mega Symbol Animation: Starts after 1 second (frame 40) and lasts 3.5 seconds (140 frames until frame 180)
    if symbol_bitmap && fp["mega_symbol"]
      if i >= 40 && i < 180
        sym_progress = i - 40 # 0 to 140
        if sym_progress < 30
          progress = sym_progress.to_f / 30.0
          smooth_scale = Math.sin(progress * Math::PI / 2)
          fp["mega_symbol"].zoom_x = smooth_scale
          fp["mega_symbol"].zoom_y = smooth_scale
          fp["mega_symbol"].opacity = (progress * 255).to_int
          fp["mega_symbol"].y = (target_symbol_y + 30) - (30 * smooth_scale)
        elsif sym_progress >= 110
          progress = (sym_progress - 110).to_f / 30.0
          smooth_scale = Math.cos(progress * Math::PI / 2)
          fp["mega_symbol"].zoom_x = [smooth_scale, 0.0].max
          fp["mega_symbol"].zoom_y = [smooth_scale, 0.0].max
          fp["mega_symbol"].opacity = ([smooth_scale, 0.0].max * 255).to_int
          fp["mega_symbol"].y = target_symbol_y - (25 * (1.0 - smooth_scale))
        else
          fp["mega_symbol"].y = target_symbol_y
          fp["mega_symbol"].zoom_x = 1.0 + 0.03 * Math.sin(i * 0.2)
          fp["mega_symbol"].zoom_y = 1.0 + 0.03 * Math.sin(i * 0.2)
          fp["mega_symbol"].opacity = 255
        end

        sr = (127 + 127 * Math.sin(i * 0.25)).to_int
        sg = (127 + 127 * Math.sin(i * 0.25 + 2.09)).to_int
        sb = (127 + 127 * Math.sin(i * 0.25 + 4.18)).to_int
        fp["mega_symbol"].color = Color.new(sr, sg, sb, 150)
      elsif i >= 180
        fp["mega_symbol"].opacity = 0
      end
    end

    # 3. Circle Sparkles: Runs for 4.5 seconds (180 frames) starting instantly
    if i < 180
      sparkle_bitmap.clear

      sparkle_particles.each do |p|
        p[:x] += p[:vx]
        p[:y] += p[:vy]
        p[:life] -= 1

        if p[:life] <= 0
          p[:x] = rand(700) - 350
          p[:y] = 120 + rand(100)
          p[:vx] = (rand(10) - 5) * 0.05
          p[:vy] = -0.3 - rand(20) * 0.02
          p[:max_life] = 90 + rand(50)
          p[:life] = p[:max_life]
          p[:alpha_mult] = 0.6 + rand(40) * 0.01
        end

        life_progress = p[:life].to_f / p[:max_life].to_f
        base_alpha = 255
        if life_progress > 0.8
          base_alpha = ((1.0 - (life_progress - 0.8) / 0.2) * 255).to_int
        elsif life_progress < 0.2
          base_alpha = ((life_progress / 0.2) * 255).to_int
        end
        base_alpha = [[0, base_alpha].max, 255].min

        alpha = (base_alpha * p[:alpha_mult]).to_int

        pulse = 1.0 + 0.25 * Math.sin((i + p[:pulse_seed]) * 0.12)
        sz = (p[:size] * pulse).to_i
        sz = 4 if sz < 4

        sx = cx + p[:x]
        sy = cy + p[:y]

        col_outer = Color.new(255, 255, 255, alpha)
        col_inner = Color.new(255, 255, 220, alpha)

        sparkle_bitmap.fill_rect(sx.to_i - sz/2, sy.to_i - sz/4, sz, sz/2, col_outer)
        sparkle_bitmap.fill_rect(sx.to_i - sz/4, sy.to_i - sz/2, sz/2, sz, col_outer)
        sparkle_bitmap.fill_rect(sx.to_i - sz/4, sy.to_i - sz/4, sz/2, sz/2, col_inner)
      end
    elsif i == 180 && fp["sparkles_sprite"]
      fp["sparkles_sprite"].bitmap.clear rescue nil
    end

    @scene.wait(1, true)
  end

  if fp["sparkles_sprite"]
    fp["sparkles_sprite"].bitmap.dispose rescue nil
    fp["sparkles_sprite"].dispose
    fp.delete("sparkles_sprite")
  end

  #-----------------------------------------------------------------------------
  # Step 6: Smooth Fade Out Effect (Background, Image BG, and Mega Sprite fade out)
  #-----------------------------------------------------------------------------
  for i in 0...16
    fp["black_bg"].opacity -= 16
    fp["bg_sprite"].opacity -= 16
    fp["mega_sprite"].opacity -= 16 if fp["mega_sprite"]
    @scene.wait(1, true)
  end

  #-----------------------------------------------------------------------------
  # Step 7: Sequence Ends Completely & Return to Battle Screen Cleanly
  #-----------------------------------------------------------------------------
  pbDisposeSpriteHash(fp)
  cinematic_viewport.dispose rescue nil

  @targetSprite.setPokemonBitmap(pokemon, is_player_side)
  @targetDatabox.refresh

  @battlers.each_with_index do |b, i|
    next if !b
    @sprites["pokemon_#{i}"].visible = true if @sprites["pokemon_#{i}"]
    @sprites["dataBox_#{i}"].visible = true if isVisible[i]
  end

  @vector.reset
  @scene.wait(16, true)
  #-----------------------------------------------------------------------------
end