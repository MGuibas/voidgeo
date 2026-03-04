-- src/weapons.lua
-- Sistema de armas y gestión de ataques

local weapons = {}

-- Gestionar todas las armas
function weapons.gestionar(dt)
    -- PISTOLA
    stats.pistola.timer = stats.pistola.timer - dt
    if stats.pistola.timer <= 0 then
        local target = buscarEnemigoCercano()
        if target then
            recoil(20)
            
            local angBase = math.atan2(target.y - jugador.y, target.x - jugador.x)
            local total = stats.pistola.cantidad
            local startAng = angBase - (stats.pistola.dispersiones * (total-1)) / 2
            
            for i = 0, total-1 do
                local anguloFinal = startAng + (i * stats.pistola.dispersiones)
                if total == 1 then anguloFinal = angBase end
                
                if stats.pistola.perdigones then
                    for p = 1, stats.pistola.perdigones do
                        local angPerdigon = anguloFinal + (math.random() - 0.5) * stats.pistola.dispersion
                        table.insert(balas, {
                            x = jugador.x, y = jugador.y,
                            vx = math.cos(angPerdigon) * stats.pistola.velocidad,
                            vy = math.sin(angPerdigon) * stats.pistola.velocidad,
                            ang = angPerdigon,
                            vida = 1.5,
                            dano = stats.pistola.dano * 0.6,
                            trail = {}
                        })
                    end
                else
                    table.insert(balas, {
                        x = jugador.x, y = jugador.y,
                        vx = math.cos(anguloFinal) * stats.pistola.velocidad,
                        vy = math.sin(anguloFinal) * stats.pistola.velocidad,
                        ang = anguloFinal,
                        vida = 1.5,
                        dano = stats.pistola.dano,
                        trail = {}
                    })
                end
            end
            stats.pistola.timer = stats.pistola.cooldown
            if sonidos.disparo then sonidos.disparo:clone():play() end
        end
    end
    
    -- AURA
    if stats.aura.nivel > 0 then
        stats.aura.timer = stats.aura.timer - dt
        if stats.aura.timer <= 0 then
            local golpeo = false
            for _, e in ipairs(enemigos) do
                if distancia(jugador.x, jugador.y, e.x, e.y) < stats.aura.radio then
                    hacerDano(e, stats.aura.dano)
                    golpeo = true
                end
            end
            if golpeo then 
                crearOnda(stats.aura.radio, {1, 0.8, 0.2})
            end
            stats.aura.timer = stats.aura.cooldown
        end
    end
    
    -- ORBITAL
    if stats.orbital.nivel > 0 then
        stats.orbital.angulo = stats.orbital.angulo + stats.orbital.velocidad * dt
        
        if stats.orbital.disparaRayos then
            if not stats.orbital.rayoTimer then stats.orbital.rayoTimer = 0 end
            stats.orbital.rayoTimer = stats.orbital.rayoTimer - dt
            if stats.orbital.rayoTimer <= 0 then
                for i=1, stats.orbital.cantidad do
                    local angOrb = stats.orbital.angulo + (i * (math.pi*2 / stats.orbital.cantidad))
                    local ox = jugador.x + math.cos(angOrb) * stats.orbital.distancia
                    local oy = jugador.y + math.sin(angOrb) * stats.orbital.distancia
                    
                    local target = nil
                    local minD = 9999
                    for _, e in ipairs(enemigos) do
                        local d = distancia(ox, oy, e.x, e.y)
                        if d < 200 and d < minD then
                            minD = d
                            target = e
                        end
                    end
                    
                    if target then
                        table.insert(rayos, {
                            puntos={{x=ox, y=oy}, {x=target.x, y=target.y}},
                            objetivo=nil,
                            saltos=0,
                            dano=stats.rayo.dano * 0.5,
                            alcance=0,
                            vida=0.2,
                            golpeados={}
                        })
                        hacerDano(target, stats.rayo.dano * 0.5)
                    end
                end
                stats.orbital.rayoTimer = 1.5
            end
        end
        
        if stats.orbital.aura then
            if not stats.orbital.auraTimer then stats.orbital.auraTimer = 0 end
            stats.orbital.auraTimer = stats.orbital.auraTimer - dt
            if stats.orbital.auraTimer <= 0 then
                for i=1, stats.orbital.cantidad do
                    local angOrb = stats.orbital.angulo + (i * (math.pi*2 / stats.orbital.cantidad))
                    local ox = jugador.x + math.cos(angOrb) * stats.orbital.distancia
                    local oy = jugador.y + math.sin(angOrb) * stats.orbital.distancia
                    
                    for _, e in ipairs(enemigos) do
                        if distancia(ox, oy, e.x, e.y) < 60 then
                            hacerDano(e, stats.orbital.auraDano)
                        end
                    end
                end
                stats.orbital.auraTimer = 0.3
            end
        end
    end
    
    -- LÁSER
    if stats.laser.nivel > 0 then
        stats.laser.timer = stats.laser.timer + dt
        
        if stats.laser.circular then
            stats.laser.anguloCircular = stats.laser.anguloCircular + 2 * dt
            if stats.laser.timer > 0.1 then
                for _, e in ipairs(enemigos) do
                    local ang = math.atan2(e.y - jugador.y, e.x - jugador.x)
                    local dist = distancia(jugador.x, jugador.y, e.x, e.y)
                    local angDiff = math.abs(((ang - stats.laser.anguloCircular + math.pi) % (2*math.pi)) - math.pi)
                    if dist < stats.laser.alcance and angDiff < 0.3 then
                        hacerDano(e, stats.laser.dano)
                        crearExplosion(e.x, e.y, {1,0,0}, 3)
                    end
                end
                stats.laser.timer = 0
            end
        else
            if stats.laser.timer > 0.15 then
                local target = buscarEnemigoCercano()
                if target and distancia(jugador.x, jugador.y, target.x, target.y) < stats.laser.alcance then
                    hacerDano(target, stats.laser.dano)
                    crearExplosion(target.x, target.y, {1,0,0}, 3)
                    
                    if stats.laser.saltos then
                        local golpeados = {[target] = true}
                        local actual = target
                        for i=1, stats.laser.saltos do
                            local siguiente = nil
                            local minD = 9999
                            for _, e in ipairs(enemigos) do
                                if not golpeados[e] and e.vida > 0 then
                                    local d = distancia(actual.x, actual.y, e.x, e.y)
                                    if d < stats.laser.alcanceSalto and d < minD then
                                        minD = d
                                        siguiente = e
                                    end
                                end
                            end
                            if siguiente then
                                hacerDano(siguiente, stats.laser.dano)
                                crearExplosion(siguiente.x, siguiente.y, {1,0,0}, 3)
                                golpeados[siguiente] = true
                                actual = siguiente
                            else
                                break
                            end
                        end
                    end
                end
                stats.laser.timer = 0
            end
        end
    end
    
    -- MISILES
    if stats.misil.nivel > 0 then
        stats.misil.timer = stats.misil.timer - dt
        if stats.misil.timer <= 0 then
            for i=1, stats.misil.cantidad do
                local target = buscarEnemigoCercano()
                if target then
                    table.insert(misiles, {
                        x=jugador.x, y=jugador.y,
                        vx=0, vy=0,
                        target=target,
                        dano=stats.misil.dano,
                        velocidad=stats.misil.velocidad,
                        vida=5,
                        areaExplosion=stats.misil.areaExplosion,
                        danoArea=stats.misil.danoArea
                    })
                end
            end
            stats.misil.timer = stats.misil.cooldown
        end
    end
    
    -- ESCOPETA
    if stats.escopeta.nivel > 0 then
        stats.escopeta.timer = stats.escopeta.timer - dt
        if stats.escopeta.timer <= 0 then
            local target = buscarEnemigoCercano()
            if target and distancia(jugador.x, jugador.y, target.x, target.y) < stats.escopeta.alcance then
                local angBase = math.atan2(target.y - jugador.y, target.x - jugador.x)
                for i=1, stats.escopeta.perdigones do
                    local ang = angBase + (math.random() - 0.5) * 1.2
                    table.insert(balas, {
                        x=jugador.x, y=jugador.y,
                        vx=math.cos(ang) * 400,
                        vy=math.sin(ang) * 400,
                        ang=ang,
                        vida=0.4,
                        dano=stats.escopeta.dano,
                        trail={},
                        escopeta=true,
                        explosiva=stats.escopeta.explosiva
                    })
                end
                recoil(30)
                stats.escopeta.timer = stats.escopeta.cooldown
            end
        end
    end
    
    -- RAYO
    if stats.rayo.nivel > 0 then
        stats.rayo.timer = stats.rayo.timer - dt
        if stats.rayo.timer <= 0 then
            local target = buscarEnemigoCercano()
            if target then
                table.insert(rayos, {
                    puntos={{x=jugador.x, y=jugador.y}},
                    objetivo=target,
                    saltos=stats.rayo.saltos,
                    dano=stats.rayo.dano,
                    alcance=stats.rayo.alcance,
                    vida=0.3,
                    golpeados={}
                })
                stats.rayo.timer = stats.rayo.cooldown
            end
        end
    end
    
    -- LANZALLAMAS
    if stats.flamethrower.nivel > 0 then
        stats.flamethrower.timer = stats.flamethrower.timer - dt
        if stats.flamethrower.timer <= 0 then
            local target = buscarEnemigoCercano()
            if target and distancia(jugador.x, jugador.y, target.x, target.y) < stats.flamethrower.alcance then
                local angBase = math.atan2(target.y - jugador.y, target.x - jugador.x)
                for i=1, 8 do
                    local ang = angBase + (math.random() - 0.5) * math.rad(stats.flamethrower.ancho)
                    local dist = math.random(50, stats.flamethrower.alcance)
                    table.insert(llamas, {
                        x=jugador.x + math.cos(ang) * 20,
                        y=jugador.y + math.sin(ang) * 20,
                        vx=math.cos(ang) * dist * 2,
                        vy=math.sin(ang) * dist * 2,
                        vida=0.5,
                        dano=stats.flamethrower.dano,
                        size=math.random(6,10),
                        electrico=stats.flamethrower.electrico
                    })
                end
                stats.flamethrower.timer = stats.flamethrower.cooldown
            end
        end
    end
    
    -- BOMBA
    if stats.bomba.nivel > 0 then
        stats.bomba.timer = stats.bomba.timer - dt
        if stats.bomba.timer <= 0 then
            local cantidad = stats.bomba.cantidad or 1
            for i=1, cantidad do
                local offsetX = (i - 1) * 40 - ((cantidad - 1) * 20)
                table.insert(bombas, {
                    x=jugador.x + offsetX,
                    y=jugador.y,
                    timer=1.5,
                    dano=stats.bomba.dano,
                    radio=stats.bomba.radio
                })
            end
            stats.bomba.timer = stats.bomba.cooldown
        end
    end
    
    -- DRONES
    if stats.drone.nivel > 0 then
        while #stats.drone.drones < stats.drone.cantidad do
            local ang = math.random() * math.pi * 2
            table.insert(stats.drone.drones, {
                x=jugador.x + math.cos(ang) * 80,
                y=jugador.y + math.sin(ang) * 80,
                angulo=ang,
                timer=0
            })
        end
        
        for _, drone in ipairs(stats.drone.drones) do
            drone.angulo = drone.angulo + 2 * dt
            drone.x = lerp(drone.x, jugador.x + math.cos(drone.angulo) * 80, 5 * dt)
            drone.y = lerp(drone.y, jugador.y + math.sin(drone.angulo) * 80, 5 * dt)
            
            drone.timer = drone.timer - dt
            if drone.timer <= 0 then
                local target = buscarEnemigoCercano()
                if target and distancia(drone.x, drone.y, target.x, target.y) < 300 then
                    local ang = math.atan2(target.y - drone.y, target.x - drone.x)
                    table.insert(balas, {
                        x=drone.x, y=drone.y,
                        vx=math.cos(ang) * 400,
                        vy=math.sin(ang) * 400,
                        ang=ang,
                        vida=1.0,
                        dano=stats.drone.dano,
                        trail={}
                    })
                    drone.timer = stats.drone.cooldown
                end
            end
        end
    end
    
    -- SHURIKEN
    if stats.shuriken.nivel > 0 then
        stats.shuriken.timer = stats.shuriken.timer - dt
        if stats.shuriken.timer <= 0 then
            for i=1, stats.shuriken.cantidad do
                local ang = (math.pi * 2 / stats.shuriken.cantidad) * i + tiempoJuego
                table.insert(shurikens, {
                    x=jugador.x,
                    y=jugador.y,
                    vx=math.cos(ang) * stats.shuriken.velocidad,
                    vy=math.sin(ang) * stats.shuriken.velocidad,
                    ang=ang,
                    rotacion=0,
                    vida=2.0,
                    dano=stats.shuriken.dano,
                    golpeados={}
                })
            end
            stats.shuriken.timer = stats.shuriken.cooldown
        end
    end
    
    -- CADENA DE RELÁMPAGOS
    if stats.cadena.nivel > 0 then
        stats.cadena.timer = stats.cadena.timer - dt
        if stats.cadena.timer <= 0 then
            local target = buscarEnemigoCercano()
            if target then
                table.insert(cadenas, {
                    puntos={{x=jugador.x, y=jugador.y}},
                    objetivo=target,
                    saltos=stats.cadena.saltos,
                    dano=stats.cadena.dano,
                    alcance=250,
                    vida=0.5,
                    golpeados={}
                })
                stats.cadena.timer = stats.cadena.cooldown
            end
        end
    end
    
    -- TORNADO
    if stats.tornado.nivel > 0 then
        stats.tornado.angulo = stats.tornado.angulo + stats.tornado.velocidad * dt
        stats.tornado.timer = stats.tornado.timer - dt
        if stats.tornado.timer <= 0 then
            for _, e in ipairs(enemigos) do
                local d = distancia(jugador.x, jugador.y, e.x, e.y)
                if d < stats.tornado.radio then
                    hacerDano(e, stats.tornado.dano)
                    local ang = math.atan2(jugador.y - e.y, jugador.x - e.x)
                    e.x = e.x + math.cos(ang) * 100 * dt
                    e.y = e.y + math.sin(ang) * 100 * dt
                end
            end
            stats.tornado.timer = stats.tornado.cooldown
        end
    end
    
    -- ESPADAS ORBITALES
    if stats.espada.nivel > 0 then
        stats.espada.angulo = stats.espada.angulo + stats.espada.velocidad * dt
    end
    
    -- BOOMERANG
    if stats.boomerang.nivel > 0 then
        stats.boomerang.timer = stats.boomerang.timer - dt
        if stats.boomerang.timer <= 0 then
            local target = buscarEnemigoCercano()
            local ang = target and math.atan2(target.y - jugador.y, target.x - jugador.x) or jugador.angulo
            
            for i=1, stats.boomerang.cantidad do
                local angFinal = ang + (i-1) * 0.5
                table.insert(stats.boomerang.proyectiles, {
                    x = jugador.x, y = jugador.y,
                    vx = math.cos(angFinal) * stats.boomerang.velocidad,
                    vy = math.sin(angFinal) * stats.boomerang.velocidad,
                    estado = "ida",
                    distanciaRecorrida = 0,
                    maxDistancia = stats.boomerang.alcance,
                    golpeados = {}
                })
            end
            stats.boomerang.timer = stats.boomerang.cooldown
        end

        for i=#stats.boomerang.proyectiles, 1, -1 do
            local b = stats.boomerang.proyectiles[i]
            local vel = stats.boomerang.velocidad
            
            if b.estado == "ida" then
                b.x = b.x + b.vx * dt
                b.y = b.y + b.vy * dt
                b.distanciaRecorrida = b.distanciaRecorrida + vel * dt
                
                if b.distanciaRecorrida >= b.maxDistancia then
                    b.estado = "vuelta"
                    b.golpeados = {}
                end
            elseif b.estado == "vuelta" then
                local angVuelta = math.atan2(jugador.y - b.y, jugador.x - b.x)
                b.vx = math.cos(angVuelta) * (vel * 1.5)
                b.vy = math.sin(angVuelta) * (vel * 1.5)
                b.x = b.x + b.vx * dt
                b.y = b.y + b.vy * dt
                
                if distancia(b.x, b.y, jugador.x, jugador.y) < 20 then
                    table.remove(stats.boomerang.proyectiles, i)
                end
            end
            
            for _, e in ipairs(enemigos) do
                if not b.golpeados[e] and distancia(b.x, b.y, e.x, e.y) < 20 then
                    hacerDano(e, stats.boomerang.dano)
                    b.golpeados[e] = true
                    if stats.boomerang.electrico and math.random() < 0.3 then
                        e.congelado = 1
                    end
                end
            end
        end
    end

    -- AGUJERO NEGRO
    if stats.agujero.nivel > 0 then
        stats.agujero.timer = stats.agujero.timer - dt
        
        -- 1. AL CREAR EL AGUJERO, AÑADIMOS UN TIMER DE DAÑO (tickTimer)
        if stats.agujero.timer <= 0 then
            local x = jugador.x + math.random(-200, 200)
            local y = jugador.y + math.random(-200, 200)
            -- Añadimos tickTimer = 0 para que haga daño nada más nacer
            table.insert(stats.agujero.activos, {x=x, y=y, vida=stats.agujero.duracion, tickTimer=0})
            stats.agujero.timer = stats.agujero.cooldown
        end
        
        for i=#stats.agujero.activos, 1, -1 do
            local a = stats.agujero.activos[i]
            a.vida = a.vida - dt
            
            -- 2. GESTIONAR EL TICK DE DAÑO
            -- Restamos tiempo al tick. Si llega a 0, está listo para pegar.
            a.tickTimer = a.tickTimer - dt
            local puedeHacerDano = false
            
            if a.tickTimer <= 0 then
                puedeHacerDano = true
                a.tickTimer = 0.2 -- Hacemos daño cada 0.2 segundos (5 veces por seg)
            end

            for _, e in ipairs(enemigos) do
                local d = distancia(a.x, a.y, e.x, e.y)
                
                -- LA ATRACCIÓN SIGUE SIENDO FLUIDA (CADA FRAME)
                if d < stats.agujero.radio * 2 then
                    local ang = math.atan2(a.y - e.y, a.x - e.x)
                    e.x = e.x + math.cos(ang) * 150 * dt
                    e.y = e.y + math.sin(ang) * 150 * dt
                    
                    -- EL DAÑO SOLO OCURRE SI EL TICK ESTÁ LISTO
                    if d < stats.agujero.radio and puedeHacerDano then
                        -- 3. QUITAMOS EL * dt PARA QUE HAGA EL DAÑO COMPLETO
                        -- Opcional: dividimos entre 3 o 4 si queremos balancearlo por ser rápido
                        hacerDano(e, stats.agujero.dano) 
                    end
                end
            end
            
            if a.vida <= 0 then
                if stats.agujero.nova then
                    crearExplosion(a.x, a.y, {0.5, 0, 1}, 20)
                    for _, e in ipairs(enemigos) do
                        if distancia(a.x, a.y, e.x, e.y) < 150 then
                            hacerDano(e, stats.agujero.dano * 10)
                        end
                    end
                end
                table.remove(stats.agujero.activos, i)
            end
        end
    end
end

return weapons
