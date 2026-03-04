-- src/entities.lua
-- Sistema de entidades: balas, gemas, powerups, proyectiles

local entities = {}

-- Actualizar balas del jugador
function entities.actualizarBalas(dt)
    for i=#balas,1,-1 do
        local b = balas[i]
        table.insert(b.trail, 1, {x=b.x, y=b.y})
        if #b.trail > 5 then table.remove(b.trail) end
        
        b.x = b.x + b.vx * dt
        b.y = b.y + b.vy * dt
        b.vida = b.vida - dt
        
        local choco = false
        for _, e in ipairs(enemigos) do
            if distancia(b.x, b.y, e.x, e.y) < e.radio + 8 then
                hacerDano(e, b.dano)
                crearExplosionMejorada(b.x, b.y, {0,1,1}, 8)
                
                if b.explosiva and b.escopeta then
                    addScreenShake(8)
                    for _, e2 in ipairs(enemigos) do
                        if e2 ~= e and distancia(b.x, b.y, e2.x, e2.y) < 50 then
                            hacerDano(e2, b.dano * 0.5)
                        end
                    end
                end
                
                if sonidos.hit then sonidos.hit:clone():play() end
                choco = true
                break
            end
        end
        if b.vida <= 0 or choco then table.remove(balas, i) end
    end
end

-- Actualizar balas enemigas
function entities.actualizarBalasEnemigas(dt)
    for i=#balasEnemigas,1,-1 do
        local b = balasEnemigas[i]
        b.x = b.x + b.vx * dt
        b.y = b.y + b.vy * dt
        b.vida = b.vida - dt
        
        if distancia(b.x, b.y, jugador.x, jugador.y) < 15 then
            if jugador.invencible <= 0 and jugador.dashInvencible <= 0 and jugador.escudo <= 0 then
                local danoRecibido = b.dano * (1 - jugador.armadura)
                jugador.vida = jugador.vida - danoRecibido
                juice.flashPlayer = 0.5
                
                local ang = math.atan2(b.y - jugador.y, b.x - jugador.x)
                table.insert(danoIndicadores, {angulo=ang, vida=0.5, dano=danoRecibido})
                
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
            crearExplosion(b.x, b.y, {1,0.5,0}, 5)
            table.remove(balasEnemigas, i)
        elseif b.vida <= 0 then
            table.remove(balasEnemigas, i)
        end
    end
end

-- Actualizar misiles
function entities.actualizarMisiles(dt)
    for i=#misiles,1,-1 do
        local m = misiles[i]
        m.vida = m.vida - dt
        
        if m.target and m.target.vida > 0 then
            local ang = math.atan2(m.target.y - m.y, m.target.x - m.x)
            m.vx = lerp(m.vx, math.cos(ang) * m.velocidad, 5 * dt)
            m.vy = lerp(m.vy, math.sin(ang) * m.velocidad, 5 * dt)
        end
        
        m.x = m.x + m.vx * dt
        m.y = m.y + m.vy * dt
        
        for _, e in ipairs(enemigos) do
            if distancia(m.x, m.y, e.x, e.y) < e.radio + 10 then
                hacerDano(e, m.dano)
                crearExplosionMejorada(m.x, m.y, {1,0.5,0}, 25)
                addScreenShake(12)
                
                if stats.misil.areaExplosion then
                    for _, e2 in ipairs(enemigos) do
                        if e2 ~= e and distancia(m.x, m.y, e2.x, e2.y) < stats.misil.areaExplosion then
                            hacerDano(e2, stats.misil.danoArea)
                            crearExplosionMejorada(e2.x, e2.y, {1,0.8,0}, 12)
                        end
                    end
                end
                
                table.remove(misiles, i)
                break
            end
        end
        
        if m.vida <= 0 then table.remove(misiles, i) end
    end
end

-- Actualizar rayos
function entities.actualizarRayos(dt)
    for i=#rayos,1,-1 do
        local r = rayos[i]
        r.vida = r.vida - dt
        
        if #r.puntos <= r.saltos and r.objetivo and r.objetivo.vida > 0 then
            local ultimo = r.puntos[#r.puntos]
            table.insert(r.puntos, {x=r.objetivo.x, y=r.objetivo.y})
            r.golpeados[r.objetivo] = true
            hacerDano(r.objetivo, r.dano)
            
            local siguiente = nil
            local minD = 9999
            for _, e in ipairs(enemigos) do
                if not r.golpeados[e] and e.vida > 0 then
                    local d = distancia(r.objetivo.x, r.objetivo.y, e.x, e.y)
                    if d < r.alcance and d < minD then
                        minD = d
                        siguiente = e
                    end
                end
            end
            r.objetivo = siguiente
        end
        
        if r.vida <= 0 then table.remove(rayos, i) end
    end
end

-- Actualizar llamas
function entities.actualizarLlamas(dt)
    for i=#llamas,1,-1 do
        local l = llamas[i]
        l.x = l.x + l.vx * dt
        l.y = l.y + l.vy * dt
        l.vx = l.vx * 0.95
        l.vy = l.vy * 0.95
        l.vida = l.vida - dt
        l.size = l.size * 0.98
        
        for _, e in ipairs(enemigos) do
            if distancia(l.x, l.y, e.x, e.y) < e.radio + l.size then
                hacerDano(e, l.dano)
                l.vida = 0
                break
            end
        end
        
        if l.vida <= 0 then table.remove(llamas, i) end
    end
end

-- Actualizar bombas
function entities.actualizarBombas(dt)
    for i=#bombas,1,-1 do
        local b = bombas[i]
        b.timer = b.timer - dt
        
        if b.timer <= 0 then
            for _, e in ipairs(enemigos) do
                if distancia(b.x, b.y, e.x, e.y) < b.radio then
                    hacerDano(e, b.dano)
                end
            end
            crearExplosion(b.x, b.y, {1, 0.5, 0}, 40)
            if sonidos.explosion then sonidos.explosion:clone():play() end
            table.remove(bombas, i)
        end
    end
end

-- Actualizar shurikens
function entities.actualizarShurikens(dt)
    for i=#shurikens,1,-1 do
        local s = shurikens[i]
        s.x = s.x + s.vx * dt
        s.y = s.y + s.vy * dt
        s.rotacion = s.rotacion + 10 * dt
        s.vida = s.vida - dt
        
        for _, e in ipairs(enemigos) do
            if not s.golpeados[e] and distancia(s.x, s.y, e.x, e.y) < e.radio + 10 then
                hacerDano(e, s.dano)
                s.golpeados[e] = true
                crearExplosion(s.x, s.y, {0.5, 0.5, 1}, 5)
            end
        end
        
        if s.vida <= 0 then table.remove(shurikens, i) end
    end
end

-- Actualizar cadenas de relámpagos
function entities.actualizarCadenas(dt)
    for i=#cadenas,1,-1 do
        local c = cadenas[i]
        c.vida = c.vida - dt
        
        if #c.puntos <= c.saltos and c.objetivo and c.objetivo.vida > 0 then
            local ultimo = c.puntos[#c.puntos]
            table.insert(c.puntos, {x=c.objetivo.x, y=c.objetivo.y})
            c.golpeados[c.objetivo] = true
            hacerDano(c.objetivo, c.dano)
            
            local siguiente = nil
            local minD = 9999
            for _, e in ipairs(enemigos) do
                if not c.golpeados[e] and e.vida > 0 then
                    local d = distancia(c.objetivo.x, c.objetivo.y, e.x, e.y)
                    if d < c.alcance and d < minD then
                        minD = d
                        siguiente = e
                    end
                end
            end
            c.objetivo = siguiente
        end
        
        if c.vida <= 0 then table.remove(cadenas, i) end
    end
end

-- Actualizar gemas
function entities.actualizarGemas(dt)
    for i=#gemas,1,-1 do
        local g = gemas[i]
        local d = distancia(jugador.x, jugador.y, g.x, g.y)
        if d < jugador.imang then g.magnet = true end
        if g.magnet then
            local ang = math.atan2(jugador.y - g.y, jugador.x - g.x)
            g.x = g.x + math.cos(ang) * 500 * dt
            g.y = g.y + math.sin(ang) * 500 * dt
        end
        if d < 20 then
            local xpMult = combo.multiplicador * (jugador.xpMultiplicador or 1.0)
            if eventos.goldMultiplier then xpMult = xpMult * eventos.goldMultiplier end
            local xpGanado = math.floor(g.valor * xpMult)
            jugador.xp = jugador.xp + xpGanado
            if combo.multiplicador > 1.0 or eventos.goldMultiplier then
                local multText = string.format("%.1f", xpMult)
                table.insert(textos, {x=g.x, y=g.y-10, txt="+"..xpGanado.." XP x"..multText, vida=0.8, vy=-40})
            end
            if jugador.xp >= jugador.xpSiguiente then
                jugador.xp = jugador.xp - jugador.xpSiguiente
                jugador.xpSiguiente = math.floor(jugador.xpSiguiente * (1.4 - datosGuardados.mejoras.xp * 0.02))
                jugador.nivel = jugador.nivel + 1
                if sonidos.levelup then sonidos.levelup:play() end
                generarOpcionesLevelUp()
                estado = "levelup"
                addFreeze(0.2)
            end
            if sonidos.coin then sonidos.coin:clone():play() end
            table.remove(gemas, i)
        end
    end
end

-- Spawn powerup
function entities.spawnPowerup(x, y)
    -- Añadido "botiquin" a la lista
    local tipos = {"escudo", "velocidad", "dano", "invencible", "botiquin"}
    local tipo = tipos[math.random(#tipos)]
    
    -- Lógica inteligente: Si la vida es baja (< 40%), hay 30% extra de chance de que salga botiquín
    if jugador.vida < (jugador.vidaMax * 0.4) and math.random() < 0.3 then
        tipo = "botiquin"
    end

    -- Le damos un poco más de vida (15s) para que no desaparezca tan rápido
    table.insert(powerups, {x=x, y=y, tipo=tipo, vida=15})
end

-- Actualizar powerups
function entities.actualizarPowerups(dt)
    for i=#powerups,1,-1 do
        local p = powerups[i]
        p.vida = p.vida - dt
        
        -- Aumenté un poco el radio de recogida a 30 para que sea más fácil agarrarlos
        if distancia(jugador.x, jugador.y, p.x, p.y) < 30 then
            
            if p.tipo == "escudo" then
                jugador.escudo = 8
                table.insert(textos, {x=p.x, y=p.y-20, txt="ESCUDO!", vida=1, vy=-50})
            
            elseif p.tipo == "velocidad" then
                jugador.velocidad = jugador.velocidadBase * 2
                table.insert(textos, {x=p.x, y=p.y-20, txt="VELOCIDAD x2!", vida=1, vy=-50})
                jugador.velocidadTimer = 8
            
            elseif p.tipo == "dano" then
                jugador.multiplicadorDano = jugador.multiplicadorDanoBase * 2
                table.insert(textos, {x=p.x, y=p.y-20, txt="DAÑO x2!", vida=1, vy=-50})
                jugador.danoTimer = 8
            
            elseif p.tipo == "invencible" then
                jugador.invencible = 5
                table.insert(textos, {x=p.x, y=p.y-20, txt="INVENCIBLE!", vida=1, vy=-50})
            
            -- === AQUÍ ESTÁ LA LÓGICA DEL BOTIQUÍN ===
            elseif p.tipo == "botiquin" then
                jugador.vida = jugador.vidaMax -- Curar al máximo
                -- Texto verde indicando la cura
                table.insert(textos, {x=p.x, y=p.y-20, txt="SALUD MÁXIMA!", vida=1.5, vy=-50, color={0,1,0}}) 
                -- Usamos el sonido de moneda o levelup como feedback positivo
                if sonidos.coin then sonidos.coin:clone():play() end
            end
            
            table.remove(powerups, i)
        elseif p.vida <= 0 then
            table.remove(powerups, i)
        end
    end
    
    -- Resetear buffs temporales
    if jugador.velocidadTimer then
        jugador.velocidadTimer = jugador.velocidadTimer - dt
        if jugador.velocidadTimer <= 0 then
            jugador.velocidad = jugador.velocidadBase
            jugador.velocidadTimer = nil
        end
    end
    
    if jugador.danoTimer then
        jugador.danoTimer = jugador.danoTimer - dt
        if jugador.danoTimer <= 0 then
            jugador.multiplicadorDano = jugador.multiplicadorDanoBase
            jugador.danoTimer = nil
        end
    end
end

return entities
