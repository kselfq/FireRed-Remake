#===============================================================================
# Fast & Full-Closing Iris Flag for Existing Transfer Player Events (v21.1)
#===============================================================================
module ManualIrisConfig
  IRIS_OUT_FILE = "Graphics/Transitions/iris_out"
  IRIS_IN_FILE  = "Graphics/Transitions/iris_in"
  DURATION      = 10  # Frames per half (lower = faster; try 8 for ultra-snappy)
  VAGUE         = 0   # 0 = crisp hard circle edge
end

$use_iris_transfer = false

# Call this in a Script command right BEFORE a normal "Transfer Player" command
def pbNextTransferIris
  $use_iris_transfer = true
end

class Scene_Map
  alias iris_transfer_player transfer_player unless method_defined?(:iris_transfer_player)

  def transfer_player(cancelVehicles = true)
    if $use_iris_transfer
      $use_iris_transfer = false

      # 1. Freeze current map and create a black overlay to close into
      Graphics.freeze
      black_vp = Viewport.new(0, 0, Graphics.width, Graphics.height)
      black_vp.z = 99999
      black_spr = Sprite.new(black_vp)
      black_spr.bitmap = Bitmap.new(Graphics.width, Graphics.height)
      black_spr.bitmap.fill_rect(0, 0, Graphics.width, Graphics.height, Color.new(0, 0, 0))

      # Iris-Out (shrinking circle closes completely to black)
      Graphics.transition(ManualIrisConfig::DURATION, ManualIrisConfig::IRIS_OUT_FILE, ManualIrisConfig::VAGUE)
      Graphics.update # Forces the final 100% closed black frame to finish

      # 2. Execute the map transfer with Essentials' default tone fade disabled
      $game_temp.player_transferring = false
      if $game_map.map_id != $game_temp.player_new_map_id
        $map_factory.setup($game_temp.player_new_map_id)
      end
      $game_player.moveto($game_temp.player_new_x, $game_temp.player_new_y)
      case $game_temp.player_new_direction
      when 2 then $game_player.turn_down
      when 4 then $game_player.turn_left
      when 6 then $game_player.turn_right
      when 8 then $game_player.turn_up
      end
      $game_player.straighten
      $game_map.update
      disposeSpritesets
      GC.start
      createSpritesets
      if $game_temp.transition_processing
        $game_temp.transition_processing = false
        Graphics.transition(20)
      end
      $game_map.autoplay
      Graphics.frame_reset
      Input.update

      # 3. Freeze black screen, remove black sprite, and Iris-In to the new map
      Graphics.freeze
      black_spr.bitmap.dispose
      black_spr.dispose
      black_vp.dispose

      Graphics.transition(ManualIrisConfig::DURATION, ManualIrisConfig::IRIS_IN_FILE, ManualIrisConfig::VAGUE)
      Graphics.update # Forces the final 100% open frame to finish
    else
      iris_transfer_player(cancelVehicles)
    end
  end
end