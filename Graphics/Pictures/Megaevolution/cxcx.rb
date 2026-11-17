#===============================================================================
#  Common Animation: MEGAEVOLUTION (Black Base + 2-Second Background Fade-In)
#===============================================================================
EliteBattle.defineCommonAnimation(:MEGAEVOLUTION2) do
  #-----------------------------------------------------------------------------
  # Step 1: Hide UI Databoxes and Battle Sprites Silently
  #-----------------------------------------------------------------------------
  isVisible = []
  @battlers.each_with_index do |b, i|
    isVisible.push(false)
    next if !b
    isVisible[i] = @sprites["dataBox_#{i}"].visible
    @sprites["dataBox_#{i}"].visible = false
    @sprites["pokemon_#{i}"].visible = false if @sprites["pokemon_#{i}"]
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

  # Helper method to resolve EBDX front sprites from folders for any form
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
  # Step 2: Preload All 46 Animation Frames Immediately
  #-----------------------------------------------------------------------------
  animation_bitmaps = []
  for f in 1..49
    fname = sprintf("Megaevolution/%02d", f)
    bmp = RPG::Cache.picture(fname) rescue nil
    animation_bitmaps.push(bmp) if bmp
  end

  #-----------------------------------------------------------------------------
  # Step 3: Initialize Layers (Black Base, Custom Image BG, Base Sprite, Animation)
  #-----------------------------------------------------------------------------
  # 1. Solid black background layer (stays fully opaque underneath)
  fp["black_bg"] = Sprite.new(cinematic_viewport)
  fp["black_bg"].bitmap = Bitmap.new(Graphics.width, Graphics.height)
  fp["black_bg"].bitmap.fill_rect(0, 0, Graphics.width, Graphics.height, Color.new(0, 0, 0))
  fp["black_bg"].z = 1
  fp["black_bg"].opacity = 255

  # 2. Custom image background layer (starts at opacity 0 for 2-second fade-in)
  fp["bg_sprite"] = Sprite.new(cinematic_viewport)
  fp["bg_sprite"].bitmap = RPG::Cache.picture("megabg") rescue Bitmap.new(Graphics.width, Graphics.height)
  fp["bg_sprite"].z = 2
  fp["bg_sprite"].opacity = 0

  # 3. Pokémon base form front sprite
  fp["mega_sprite"] = Sprite.new(cinematic_viewport)
  fp["mega_sprite"].z = 10
  fp["mega_sprite"].bitmap = get_ebdx_front_bitmap.call(pokemon, false)
  fp["mega_sprite"].opacity = 0

  bw = fp["mega_sprite"].bitmap ? fp["mega_sprite"].bitmap.width : 128
  bh = fp["mega_sprite"].bitmap ? fp["mega_sprite"].bitmap.height : 128
  fp["mega_sprite"].ox = bw / 2
  fp["mega_sprite"].oy = bh / 2
  fp["mega_sprite"].x = cx
  fp["mega_sprite"].y = cy
  fp["mega_sprite"].zoom_x = 1.0
  fp["mega_sprite"].zoom_y = 1.0

  # 4. Animation frame sequence sprite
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

  # Simultaneously fade in the Pokémon sprite and the frame sequence (quick 12 ticks)
  for i in 0...12
    fp["mega_sprite"].opacity += 21
    fp["anim_frame"].opacity += 21
    @scene.wait(1, true)
  end
  fp["mega_sprite"].opacity = 255
  fp["anim_frame"].opacity = 255

  #-----------------------------------------------------------------------------
  # Step 4: Play 12 FPS Image Sequence (128 ticks) while Background Fades In over 2 Seconds (80 ticks)
  #-----------------------------------------------------------------------------
  pbSEPlay("DX Action") rescue nil

  total_frames = animation_bitmaps.length
  total_duration = 180 # game ticks (~3.2 seconds)

  for i in 0...total_duration
    # Soft 2-second fade-in for custom background image (80 frames total = ~3.23 opacity increase per tick)
    if i < 80
      fp["bg_sprite"].opacity = [255, fp["bg_sprite"].opacity + 3.2].min
    else
      fp["bg_sprite"].opacity = 255
    end

    if total_frames > 0
      current_frame_index = (i * total_frames / total_duration).floor
      current_frame_index = total_frames - 1 if current_frame_index >= total_frames
      
      fp["anim_frame"].bitmap = animation_bitmaps[current_frame_index]
      if fp["anim_frame"].bitmap
        fp["anim_frame"].ox = fp["anim_frame"].bitmap.width / 2
        fp["anim_frame"].oy = fp["anim_frame"].bitmap.height / 2
        fp["anim_frame"].x = cx
        fp["anim_frame"].y = cy - 16
      end
    end

    # Midway through animation (frame 64): trigger Mega form data and swap to MEGA front sprite
    if i == 90
      pokemon.makeMega if pokemon.respond_to?(:makeMega)
      
      new_bmp = get_ebdx_front_bitmap.call(pokemon, true)
      if new_bmp
        fp["mega_sprite"].bitmap.dispose if fp["mega_sprite"].bitmap
        fp["mega_sprite"].bitmap = new_bmp
      end
      
      bw = fp["mega_sprite"].bitmap ? fp["mega_sprite"].bitmap.width : 128
      bh = fp["mega_sprite"].bitmap ? fp["mega_sprite"].bitmap.height : 128
      fp["mega_sprite"].ox = bw / 2
      fp["mega_sprite"].oy = bh / 2
      fp["mega_sprite"].x = cx
      fp["mega_sprite"].y = cy
      
      @targetSprite.setPokemonBitmap(pokemon, is_player_side)
      
      pbSEPlay("Anim/Powerup", 80) rescue nil
    end

    @scene.wait(1, true)
  end

  playBattlerCry(pokemon) rescue nil

  #-----------------------------------------------------------------------------
  # Step 5: Hold Last Frame (46.png) on Screen for 1 Second (40 frames)
  #-----------------------------------------------------------------------------
  if animation_bitmaps.length > 0
    fp["anim_frame"].bitmap = animation_bitmaps.last
    fp["anim_frame"].ox = fp["anim_frame"].bitmap.width / 2
    fp["anim_frame"].oy = fp["anim_frame"].bitmap.height / 2
    fp["anim_frame"].x = cx
    fp["anim_frame"].y = cy - 16
    fp["anim_frame"].opacity = 255
  end

  for i in 0...40
    @scene.wait(1, true)
  end

  #-----------------------------------------------------------------------------
  # Step 6: Remove Animation Overlay & Appreciate Clean Mega Sprite for 5 Seconds (200 frames)
  #-----------------------------------------------------------------------------
  if fp["anim_frame"]
    fp["anim_frame"].dispose
    fp.delete("anim_frame")
  end

  for i in 0...200
    @scene.wait(1, true)
  end

  #-----------------------------------------------------------------------------
  # Step 7: Smooth Fade Out Effect (Background, Image BG, and Mega Sprite fade out)
  #-----------------------------------------------------------------------------
  for i in 0...16
    fp["black_bg"].opacity -= 16
    fp["bg_sprite"].opacity -= 16
    fp["mega_sprite"].opacity -= 16 if fp["mega_sprite"]
    @scene.wait(1, true)
  end

  #-----------------------------------------------------------------------------
  # Step 8: Sequence Ends Completely & Return to Battle Screen Cleanly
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