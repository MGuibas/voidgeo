function love.conf(t)
    t.identity = "VoidGeo"
    t.version = "11.5"
    t.window.title = "Void.geo"
    -- t.window.icon = "icon.png"  -- Comentado: archivo no existe
    
    -- Android settings
    t.android = {}
    t.android.appname = "Void.geo"
    t.android.package = "com.voidgeo.game"
    t.android.versioncode = 1
    t.android.versionname = "1.0"

    t.window.width = 1280
    t.window.height = 720
    t.window.resizable = true
end
