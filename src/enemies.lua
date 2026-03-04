-- src/enemies.lua
-- Sistema de enemigos, spawn y comportamiento

local enemies = {}

-- Elegir tipo de enemigo según tiempo
function enemies.elegirTipo()
    local rand = math.random()
    if tiempoJuego < 30 then return 1 end
    if tiempoJuego < 60 then
        if rand < 0.7 then return 1
        elseif rand < 0.9 then return 4
        else return 2 end
    elseif tiempoJuego < 120 then
        if rand < 0.5 then return 1
        elseif rand < 0.7 then return 2
        elseif rand < 0.85 then return 4
        else return 3 end
    elseif tiempoJuego < 180 then
        if rand < 0.3 then return 1
        elseif rand < 0.5 then return 2
        elseif rand < 0.65 then return 3
        elseif rand < 0.8 then return 4
        elseif rand < 0.95 then return 5
        else return 8 end
    else
        if rand < 0.25 then return 1
        elseif rand < 0.4 then return 2
        elseif rand < 0.55 then return 3
        elseif rand < 0.7 then return 4
        elseif rand < 0.85 then return 5
        elseif rand < 0.95 then return 8
        else return 9 end
    end
end

-- Crear enemigo por tipo
function enemies.crear(tipo, x, y)
    local base = {x=x, y=y, tipo=tipo, flash=0, escalaX=1, escalaY=1, timer=0, orbitalTimer=0}
    local vidaMult = dificultad
    
    if tipo == 1 then -- Básico
        base.vida = 20 * vidaMult
        base.velocidad = 75
        base.radio = 12
        base.color = {1, 0.2, 0.3}
        base.xp = 5
    elseif tipo == 2 then -- Tanque
        base.vida = 60 * vidaMult
        base.velocidad = 40
        base.radio = 20
        base.color = {0.5, 0.5, 0.5}
        base.xp = 25
    elseif tipo == 3 then -- Shooter
        base.vida = 30 * vidaMult
        base.velocidad = 55
        base.radio = 14
        base.color = {1, 0.5, 0}
        base.xp = 15
        base.shootTimer = 0
    elseif tipo == 4 then -- Veloz
        base.vida = 12 * vidaMult
        base.velocidad = 150
        base.radio = 8
        base.color = {0, 1, 1}
        base.xp = 8
    elseif tipo == 5 then -- Elite
        base.vida = 80 * vidaMult
        base.velocidad = 65
        base.radio = 18
        base.color = {0.8, 0, 1}
        base.xp = 40
        base.dashTimer = 0
    elseif tipo == 8 then -- Divisor
        base.vida = 35 * vidaMult
        base.velocidad = 70
        base.radio = 16
        base.color = {0.5, 0, 0.8}
        base.xp = 18
        base.divisor = true
    elseif tipo == 9 then -- Boss Mini
        base.vida = 100 * vidaMult
        base.velocidad = 45
        base.radio = 25
        base.color = {1, 0, 0}
        base.xp = 80
        base.shootTimer = 0
        base.dashTimer = 0
        base.boss = true
    end
    return base
end

-- Spawn enemigo
function enemies.spawn(tipoForzado)
    local ang = math.random() * math.pi * 2
    local dist = 400 + math.random(100)
    local ex = jugador.x + math.cos(ang) * dist
    local ey = jugador.y + math.sin(ang) * dist
    
    local tipo = tipoForzado or enemies.elegirTipo()
    local e = enemies.crear(tipo, ex, ey)
    table.insert(enemigos, e)
end

-- Actualizar enemigos
function enemies.actualizar(dt)
    -- Spawn automático
    timerSpawn = timerSpawn - dt
    if timerSpawn <= 0 then
        enemies.spawn()
        local spawnRate
        if tiempoJuego <= 300 then
            spawnRate = 1.2 - (tiempoJuego / 300) * 0.6
        else
            spawnRate = math.max(0.1, 0.6 - ((tiempoJuego - 300) / 1700) * 0.5)
        end
        timerSpawn = spawnRate
    end

    for i=#enemigos,1,-1 do
        local e = enemigos[i]
        local ang = math.atan2(jugador.y - e.y, jugador.x - e.x)
        local dist = distancia(e.x, e.y, jugador.x, jugador.y)
        
        e.escalaX = lerp(e.escalaX, 1, 8 * dt)
        e.escalaY = lerp(e.escalaY, 1, 8 * dt)
        e.flash = math.max(0, e.flash - dt)
        e.orbitalTimer = math.max(0, e.orbitalTimer - dt)
        
        -- Comportamiento por tipo
        if e.tipo == 1 then
            e.x = e.x + math.cos(ang) * e.velocidad * dt
            e.y = e.y + math.sin(ang) * e.velocidad * dt
        elseif e.tipo == 2 then
            e.x = e.x + math.cos(ang) * e.velocidad * dt
            e.y = e.y + math.sin(ang) * e.velocidad * dt
        elseif e.tipo == 3 then
            e.shootTimer = e.shootTimer - dt
            if dist > 250 then
                e.x = e.x + math.cos(ang) * e.velocidad * dt
                e.y = e.y + math.sin(ang) * e.velocidad * dt
            elseif dist < 200 then
                e.x = e.x - math.cos(ang) * e.velocidad * dt
                e.y = e.y - math.sin(ang) * e.velocidad * dt
            end
            if e.shootTimer <= 0 and dist < 400 then
                table.insert(balasEnemigas, {
                    x=e.x, y=e.y,
                    vx=math.cos(ang)*200, vy=math.sin(ang)*200,
                    vida=3, dano=12
                })
                e.shootTimer = 2.0
            end
        elseif e.tipo == 4 then
            local zigzag = math.sin(tiempoJuego * 8) * 0.5
            e.x = e.x + math.cos(ang + zigzag) * e.velocidad * dt
            e.y = e.y + math.sin(ang + zigzag) * e.velocidad * dt
        elseif e.tipo == 5 then
            e.dashTimer = e.dashTimer - dt
            local vel = e.velocidad
            if e.dashTimer <= 0 then
                vel = vel * 3
                if e.dashTimer < -0.3 then e.dashTimer = 3.0 end
            end
            e.x = e.x + math.cos(ang) * vel * dt
            e.y = e.y + math.sin(ang) * vel * dt
        elseif e.tipo == 8 then
            e.x = e.x + math.cos(ang) * e.velocidad * dt
            e.y = e.y + math.sin(ang) * e.velocidad * dt
        elseif e.tipo == 9 then
            e.shootTimer = e.shootTimer - dt
            e.dashTimer = e.dashTimer - dt
            
            local vel = e.velocidad
            if e.dashTimer <= 0 then
                vel = vel * 2.5
                if e.dashTimer < -0.5 then e.dashTimer = 4.0 end
            end
            
            e.x = e.x + math.cos(ang) * vel * dt
            e.y = e.y + math.sin(ang) * vel * dt
            
            if e.shootTimer <= 0 and dist < 500 then
                for j=0, 2 do
                    local angDisparo = ang + (j - 1) * 0.3
                    table.insert(balasEnemigas, {
                        x=e.x, y=e.y,
                        vx=math.cos(angDisparo)*250, vy=math.sin(angDisparo)*250,
                        vida=4, dano=18
                    })
                end
                e.shootTimer = 1.5
            end
        end
        
        -- Colisión con jugador
        if distancia(jugador.x, jugador.y, e.x, e.y) < 15 + e.radio then
            if jugador.invencible <= 0 and jugador.dashInvencible <= 0 and jugador.escudo <= 0 then
                local danoRecibido = 20 * dt * (1 - jugador.armadura)
                jugador.vida = jugador.vida - danoRecibido
                juice.flashPlayer = 0.5
                
                if math.random() < 0.1 then
                    local ang = math.atan2(e.y - jugador.y, e.x - jugador.x)
                    table.insert(danoIndicadores, {angulo=ang, vida=0.5, dano=danoRecibido})
                end
                
                if jugador.vida <= 0 then 
                    estado = "gameover"
                    datosGuardados.stats.mejorTiempo = math.max(datosGuardados.stats.mejorTiempo, tiempoJuego)
                    datosGuardados.stats.mejorNivel = math.max(datosGuardados.stats.mejorNivel, jugador.nivel)
                    monedasPartida = calcularMonedas()
                    datosGuardados.monedas = datosGuardados.monedas + monedasPartida
                    verificarLogros()
                    agregarALeaderboard()
                    guardarDatos()
                end
            end
        end
        
        -- Colisión con orbitales
        if stats.orbital.nivel > 0 and e.orbitalTimer <= 0 then
            for j=1, stats.orbital.cantidad do
                local angOrb = stats.orbital.angulo + (j * (math.pi*2 / stats.orbital.cantidad))
                local ox = jugador.x + math.cos(angOrb) * stats.orbital.distancia
                local oy = jugador.y + math.sin(angOrb) * stats.orbital.distancia
                if distancia(ox, oy, e.x, e.y) < 12 + e.radio then
                    hacerDano(e, stats.orbital.dano)
                    e.orbitalTimer = 0.3
                    break
                end
            end
        end
        
        -- Colisión con espadas orbitales
        if stats.espada.nivel > 0 and e.orbitalTimer <= 0 then
            for j=1, stats.espada.cantidad do
                local angEsp = stats.espada.angulo + (j * (math.pi*2 / stats.espada.cantidad))
                local ox = jugador.x + math.cos(angEsp) * stats.espada.distancia
                local oy = jugador.y + math.sin(angEsp) * stats.espada.distancia
                if distancia(ox, oy, e.x, e.y) < 30 + e.radio then
                    hacerDano(e, stats.espada.dano)
                    crearExplosion(e.x, e.y, {1, 0, 0}, 10)
                    e.orbitalTimer = 0.2
                    break
                end
            end
        end
        
        -- Muerte
        if e.vida <= 0 then
            table.insert(gemas, {x=e.x, y=e.y, valor=e.xp, magnet=false})
            
            if e.divisor or e.tipo == 8 then
                crearExplosion(e.x, e.y, e.color, 20)
                for j=1, 2 do
                    local angDiv = math.random() * math.pi * 2
                    local nuevo = enemies.crear(1, e.x + math.cos(angDiv) * 30, e.y + math.sin(angDiv) * 30)
                    nuevo.vida = nuevo.vida * 0.5
                    nuevo.radio = 8
                    nuevo.color = e.color
                    table.insert(enemigos, nuevo)
                end
            else
                crearExplosion(e.x, e.y, e.color, 15)
            end
            
            combo.kills = combo.kills + 1
            combo.timer = combo.tiempoMax
            combo.animScale = 1.5
            
            if combo.kills == 5 then
                if sonidos.combo2 then sonidos.combo2:play() end
                combo.showText = true
                combo.textTimer = 1.5
                table.insert(textos, {x=jugador.x, y=jugador.y-50, txt="¡COMBO x5!", vida=1.5, vy=-60, combo=true})
            elseif combo.kills == 10 then
                if sonidos.combo5 then sonidos.combo5:play() end
                combo.showText = true
                combo.textTimer = 1.5
                table.insert(textos, {x=jugador.x, y=jugador.y-50, txt="¡COMBO x10!", vida=1.5, vy=-60, combo=true})
            elseif combo.kills == 20 then
                if sonidos.combo10 then sonidos.combo10:play() end
                combo.showText = true
                combo.textTimer = 1.5
                table.insert(textos, {x=jugador.x, y=jugador.y-50, txt="¡MEGA COMBO x20!", vida=2, vy=-70, combo=true})
                datosGuardados.monedas = datosGuardados.monedas + 100
                monedasPartida = monedasPartida + 100
            end
            
            if jugador.vidaPorKill then
                jugador.vida = math.min(jugador.vidaMax, jugador.vida + jugador.vidaPorKill)
            end
            
            if math.random() < 0.05 then
                spawnPowerup(e.x, e.y)
            end
            
            if oleada.activa then
                oleada.enemigosRestantes = oleada.enemigosRestantes - 1
            end
            
            enemigosMatados = enemigosMatados + 1
            datosGuardados.stats.enemigosTotal = datosGuardados.stats.enemigosTotal + 1
            monedasPartida = monedasPartida + 1
            if sonidos.explosion then sonidos.explosion:clone():play() end
            verificarLogros()
            table.remove(enemigos, i)
        end
    end
end

return enemies
