-- src/upgrades.lua
-- Sistema de mejoras y catálogo de upgrades

local upgrades = {}

-- Catálogo de mejoras disponibles
upgrades.catalogo = {
    {id="pistola_dmg", nombre="Plasma Recargado", desc="Daño Pistola +25%", 
        aplicar = function() stats.pistola.dano = stats.pistola.dano * 1.25; stats.pistola.nivel = stats.pistola.nivel + 1 end},
    {id="pistola_spd", nombre="Gatillo Automático", desc="Velocidad Disparo +20%", 
        aplicar = function() stats.pistola.cooldown = stats.pistola.cooldown * 0.8; stats.pistola.nivel = stats.pistola.nivel + 1 end},
    {id="speed", nombre="Propulsores Iónicos", desc="Velocidad Mov. +15%", 
        aplicar = function() 
            jugador.velocidad = jugador.velocidad * 1.15
            jugador.velocidadBase = jugador.velocidadBase * 1.15
        end},
    {id="vida", nombre="Nanobots Reparadores", desc="Vida Máx +30 y Curar", 
        aplicar = function() jugador.vidaMax = jugador.vidaMax + 30; jugador.vida = jugador.vidaMax end},
    {id="aura_unlock", nombre="Generador de Campo", desc="Desbloquea Aura de daño", 
        req = function() return stats.aura.nivel == 0 end,
        aplicar = function() stats.aura.nivel = 1 end},
    {id="orbital_unlock", nombre="Sistema de Defensa", desc="Desbloquea Orbitales", 
        req = function() return jugador.nivel >= 2 and stats.orbital.nivel == 0 end,
        aplicar = function() stats.orbital.nivel = 1; stats.orbital.cantidad = 1 end},
    {id="doble_canon", nombre="Multidisparo", desc="+1 Proyectil adicional", 
        req = function() return stats.pistola.nivel >= 3 end,
        aplicar = function() stats.pistola.cantidad = stats.pistola.cantidad + 1; stats.pistola.dispersiones = 0.25 end},
    {id="aura_dmg", nombre="Intensificador de Campo", desc="Daño Aura +30%", 
        req = function() return stats.aura.nivel >= 1 end,
        aplicar = function() stats.aura.dano = stats.aura.dano * 1.3; stats.aura.nivel = stats.aura.nivel + 1 end},
    {id="aura_radio", nombre="Campo Ampliado", desc="Radio Aura +25%", 
        req = function() return stats.aura.nivel >= 1 end,
        aplicar = function() stats.aura.radio = stats.aura.radio * 1.25; stats.aura.nivel = stats.aura.nivel + 1 end},
    {id="aura_speed", nombre="Pulso Rápido", desc="Velocidad Aura +25%", 
        req = function() return stats.aura.nivel >= 1 end,
        aplicar = function() stats.aura.cooldown = stats.aura.cooldown * 0.75; stats.aura.nivel = stats.aura.nivel + 1 end},
    {id="orbital_dmg", nombre="Satélites Reforzados", desc="Daño Orbital +35%", 
        req = function() return stats.orbital.nivel >= 1 end,
        aplicar = function() stats.orbital.dano = stats.orbital.dano * 1.35; stats.orbital.nivel = stats.orbital.nivel + 1 end},
    {id="orbital_extra", nombre="Satélite Extra", desc="+1 Orbital giratorio", 
        req = function() return stats.orbital.nivel >= 1 end,
        aplicar = function() stats.orbital.cantidad = stats.orbital.cantidad + 1; stats.orbital.nivel = stats.orbital.nivel + 1 end},
    {id="orbital_speed", nombre="Rotación Acelerada", desc="Velocidad Orbital +40%", 
        req = function() return stats.orbital.nivel >= 1 end,
        aplicar = function() stats.orbital.velocidad = stats.orbital.velocidad * 1.4; stats.orbital.nivel = stats.orbital.nivel + 1 end},
    {id="iman", nombre="Agujero Negro", desc="Rango recolección x2", 
        aplicar = function() jugador.imang = jugador.imang * 2 end},
    {id="laser_unlock", nombre="Láser Continuo", desc="Desbloquea Láser de energía",
        req = function() 
            if stats.laser.nivel > 0 then return false end
            for _, id in ipairs(datosGuardados.armasDesbloqueadas) do
                if id == "laser" then return true end
            end
            return false
        end,
        aplicar = function() stats.laser.nivel = 1 end},
    {id="misil_unlock", nombre="Sistema de Misiles", desc="Desbloquea Misiles teledirigidos",
        req = function() 
            if stats.misil.nivel > 0 then return false end
            for _, id in ipairs(datosGuardados.armasDesbloqueadas) do
                if id == "misil" then return true end
            end
            return false
        end,
        aplicar = function() stats.misil.nivel = 1 end},
    {id="escopeta_unlock", nombre="Escopeta de Plasma", desc="Desbloquea Escopeta de corto alcance",
        req = function() 
            if stats.escopeta.nivel > 0 then return false end
            for _, id in ipairs(datosGuardados.armasDesbloqueadas) do
                if id == "escopeta" then return true end
            end
            return false
        end,
        aplicar = function() stats.escopeta.nivel = 1 end},
    {id="rayo_unlock", nombre="Generador de Rayos", desc="Desbloquea Rayo que salta",
        req = function() 
            if stats.rayo.nivel > 0 then return false end
            for _, id in ipairs(datosGuardados.armasDesbloqueadas) do
                if id == "rayo" then return true end
            end
            return false
        end,
        aplicar = function() stats.rayo.nivel = 1 end},
    {id="flamethrower_unlock", nombre="Lanzallamas", desc="Desbloquea Lanzallamas continuo",
        req = function() 
            if stats.flamethrower.nivel > 0 then return false end
            for _, id in ipairs(datosGuardados.armasDesbloqueadas) do
                if id == "flamethrower" then return true end
            end
            return false
        end,
        aplicar = function() stats.flamethrower.nivel = 1 end},
    {id="bomba_unlock", nombre="Bombas de Plasma", desc="Desbloquea Bombas explosivas",
        req = function() 
            if stats.bomba.nivel > 0 then return false end
            for _, id in ipairs(datosGuardados.armasDesbloqueadas) do
                if id == "bomba" then return true end
            end
            return false
        end,
        aplicar = function() stats.bomba.nivel = 1 end},
    {id="drone_unlock", nombre="Drones de Combate", desc="Desbloquea Drones autónomos",
        req = function() 
            if stats.drone.nivel > 0 then return false end
            for _, id in ipairs(datosGuardados.armasDesbloqueadas) do
                if id == "drone" then return true end
            end
            return false
        end,
        aplicar = function() stats.drone.nivel = 1; stats.drone.cantidad = 1 end},
    {id="shuriken_unlock", nombre="Shurikens Giratorios", desc="Desbloquea Shurikens perforantes",
        req = function() 
            if stats.shuriken.nivel > 0 then return false end
            for _, id in ipairs(datosGuardados.armasDesbloqueadas) do
                if id == "shuriken" then return true end
            end
            return false
        end,
        aplicar = function() stats.shuriken.nivel = 1 end},
    -- Mejoras de armas existentes
    {id="laser_dmg", nombre="Amplificador Láser", desc="Daño Láser +40%",
        req = function() return stats.laser.nivel >= 1 end,
        aplicar = function() stats.laser.dano = stats.laser.dano * 1.4; stats.laser.nivel = stats.laser.nivel + 1 end},
    {id="laser_alcance", nombre="Lente de Enfoque", desc="Alcance Láser +30%",
        req = function() return stats.laser.nivel >= 1 end,
        aplicar = function() stats.laser.alcance = stats.laser.alcance * 1.3; stats.laser.nivel = stats.laser.nivel + 1 end},
    {id="misil_dmg", nombre="Cabeza Nuclear", desc="Daño Misil +35%",
        req = function() return stats.misil.nivel >= 1 end,
        aplicar = function() stats.misil.dano = stats.misil.dano * 1.35; stats.misil.nivel = stats.misil.nivel + 1 end},
    {id="misil_cantidad", nombre="Lanzamisiles Doble", desc="+1 Misil adicional",
        req = function() return stats.misil.nivel >= 1 end,
        aplicar = function() stats.misil.cantidad = stats.misil.cantidad + 1; stats.misil.nivel = stats.misil.nivel + 1 end},
    {id="escopeta_dmg", nombre="Municiones Reforzadas", desc="Daño Escopeta +35%",
        req = function() return stats.escopeta.nivel >= 1 end,
        aplicar = function() stats.escopeta.dano = stats.escopeta.dano * 1.35; stats.escopeta.nivel = stats.escopeta.nivel + 1 end},
    {id="escopeta_perdigones", nombre="Perdigones Extra", desc="+3 Perdigones",
        req = function() return stats.escopeta.nivel >= 1 end,
        aplicar = function() stats.escopeta.perdigones = stats.escopeta.perdigones + 3; stats.escopeta.nivel = stats.escopeta.nivel + 1 end},
    {id="rayo_dmg", nombre="Voltaje Extremo", desc="Daño Rayo +40%",
        req = function() return stats.rayo.nivel >= 1 end,
        aplicar = function() stats.rayo.dano = stats.rayo.dano * 1.4; stats.rayo.nivel = stats.rayo.nivel + 1 end},
    {id="rayo_saltos", nombre="Conductor Mejorado", desc="+2 Saltos del rayo",
        req = function() return stats.rayo.nivel >= 1 end,
        aplicar = function() stats.rayo.saltos = stats.rayo.saltos + 2; stats.rayo.nivel = stats.rayo.nivel + 1 end},
    {id="flamethrower_dmg", nombre="Combustible Mejorado", desc="Daño Lanzallamas +35%",
        req = function() return stats.flamethrower.nivel >= 1 end,
        aplicar = function() stats.flamethrower.dano = stats.flamethrower.dano * 1.35; stats.flamethrower.nivel = stats.flamethrower.nivel + 1 end},
    {id="bomba_dmg", nombre="Carga Nuclear", desc="Daño Bomba +40%",
        req = function() return stats.bomba.nivel >= 1 end,
        aplicar = function() stats.bomba.dano = stats.bomba.dano * 1.4; stats.bomba.nivel = stats.bomba.nivel + 1 end},
    {id="drone_dmg", nombre="Armamento Pesado", desc="Daño Drone +35%",
        req = function() return stats.drone.nivel >= 1 end,
        aplicar = function() stats.drone.dano = stats.drone.dano * 1.35; stats.drone.nivel = stats.drone.nivel + 1 end},
    {id="drone_cantidad", nombre="Escuadrón Extra", desc="+1 Drone adicional",
        req = function() return stats.drone.nivel >= 1 end,
        aplicar = function() stats.drone.cantidad = stats.drone.cantidad + 1; stats.drone.nivel = stats.drone.nivel + 1 end},
    {id="shuriken_dmg", nombre="Filo Afilado", desc="Daño Shuriken +35%",
        req = function() return stats.shuriken.nivel >= 1 end,
        aplicar = function() stats.shuriken.dano = stats.shuriken.dano * 1.35; stats.shuriken.nivel = stats.shuriken.nivel + 1 end},
    {id="shuriken_cantidad", nombre="Lanzamiento Múltiple", desc="+2 Shurikens adicionales",
        req = function() return stats.shuriken.nivel >= 1 end,
        aplicar = function() stats.shuriken.cantidad = stats.shuriken.cantidad + 2; stats.shuriken.nivel = stats.shuriken.nivel + 1 end},
    -- Nuevas armas
    {id="cadena_unlock", nombre="Cadena de Relámpagos", desc="Desbloquea Rayos infinitos",
        req = function() 
            if stats.cadena.nivel > 0 then return false end
            for _, id in ipairs(datosGuardados.armasDesbloqueadas) do
                if id == "cadena" then return true end
            end
            return false
        end,
        aplicar = function() stats.cadena.nivel = 1 end},
    {id="tornado_unlock", nombre="Generador de Tornado", desc="Desbloquea Vórtice devastador",
        req = function() 
            if stats.tornado.nivel > 0 then return false end
            for _, id in ipairs(datosGuardados.armasDesbloqueadas) do
                if id == "tornado" then return true end
            end
            return false
        end,
        aplicar = function() stats.tornado.nivel = 1 end},
    {id="espada_unlock", nombre="Espadas Orbitales", desc="Desbloquea Espadas gigantes",
        req = function() 
            if stats.espada.nivel > 0 then return false end
            for _, id in ipairs(datosGuardados.armasDesbloqueadas) do
                if id == "espada" then return true end
            end
            return false
        end,
        aplicar = function() stats.espada.nivel = 1; stats.espada.cantidad = 1 end},
    {id="cadena_dmg", nombre="Voltaje Extremo", desc="Daño Cadena +40%",
        req = function() return stats.cadena.nivel >= 1 end,
        aplicar = function() stats.cadena.dano = stats.cadena.dano * 1.4; stats.cadena.nivel = stats.cadena.nivel + 1 end},
    {id="tornado_dmg", nombre="Vórtice Potenciado", desc="Daño Tornado +35%",
        req = function() return stats.tornado.nivel >= 1 end,
        aplicar = function() stats.tornado.dano = stats.tornado.dano * 1.35; stats.tornado.nivel = stats.tornado.nivel + 1 end},
    {id="tornado_radio", nombre="Tornado Masivo", desc="Radio Tornado +30%",
        req = function() return stats.tornado.nivel >= 1 end,
        aplicar = function() stats.tornado.radio = stats.tornado.radio * 1.3; stats.tornado.nivel = stats.tornado.nivel + 1 end},
    {id="espada_dmg", nombre="Filo Mortal", desc="Daño Espada +40%",
        req = function() return stats.espada.nivel >= 1 end,
        aplicar = function() stats.espada.dano = stats.espada.dano * 1.4; stats.espada.nivel = stats.espada.nivel + 1 end},
    {id="espada_cantidad", nombre="Espada Extra", desc="+1 Espada orbital",
        req = function() return stats.espada.nivel >= 1 end,
        aplicar = function() stats.espada.cantidad = stats.espada.cantidad + 1; stats.espada.nivel = stats.espada.nivel + 1 end},
    -- Boomerang y Agujero Negro
    {id="boomerang_unlock", nombre="Boomerang Cósmico", desc="Desbloquea Boomerang que regresa",
        req = function() 
            if stats.boomerang.nivel > 0 then return false end
            for _, id in ipairs(datosGuardados.armasDesbloqueadas) do
                if id == "boomerang" then return true end
            end
            return false
        end,
        aplicar = function() stats.boomerang.nivel = 1 end},
    {id="boomerang_dmg", nombre="Filo Afilado", desc="Daño Boomerang +35%",
        req = function() return stats.boomerang.nivel >= 1 end,
        aplicar = function() stats.boomerang.dano = stats.boomerang.dano * 1.35; stats.boomerang.nivel = stats.boomerang.nivel + 1 end},
    {id="boomerang_cantidad", nombre="Boomerangs Múltiples", desc="+1 Boomerang adicional",
        req = function() return stats.boomerang.nivel >= 1 end,
        aplicar = function() stats.boomerang.cantidad = stats.boomerang.cantidad + 1; stats.boomerang.nivel = stats.boomerang.nivel + 1 end},
    {id="agujero_unlock", nombre="Singularidad", desc="Desbloquea Agujero Negro",
        req = function() 
            if stats.agujero.nivel > 0 then return false end
            for _, id in ipairs(datosGuardados.armasDesbloqueadas) do
                if id == "agujero" then return true end
            end
            return false
        end,
        aplicar = function() stats.agujero.nivel = 1 end},
    {id="agujero_dmg", nombre="Gravedad Extrema", desc="Daño Agujero +40%",
        req = function() return stats.agujero.nivel >= 1 end,
        aplicar = function() stats.agujero.dano = stats.agujero.dano * 1.4; stats.agujero.nivel = stats.agujero.nivel + 1 end},
    {id="agujero_radio", nombre="Horizonte Expandido", desc="Radio Agujero +30%",
        req = function() return stats.agujero.nivel >= 1 end,
        aplicar = function() stats.agujero.radio = stats.agujero.radio * 1.3; stats.agujero.nivel = stats.agujero.nivel + 1 end},
    -- Mejoras globales
    {id="dano_global", nombre="Sobrecarga de Energía", desc="TODO el daño +20%",
        aplicar = function() 
            jugador.multiplicadorDano = jugador.multiplicadorDano * 1.2
            jugador.multiplicadorDanoBase = jugador.multiplicadorDanoBase * 1.2
        end},
    {id="vida_max_percent", nombre="Blindaje de Titanio", desc="Vida Máx +25%",
        aplicar = function() 
            jugador.vidaMax = jugador.vidaMax * 1.25 
            jugador.vida = jugador.vida + 20 -- Cura un poco al mejorar
        end},
    {id="armadura", nombre="Escudo Reforzado", desc="Reduce daño recibido 15%",
        aplicar = function() jugador.armadura = jugador.armadura + 0.15 end},
    {id="critico", nombre="Golpe Crítico", desc="15% chance de daño x2",
        aplicar = function() jugador.critico = jugador.critico + 0.15 end},
    {id="xp_boost", nombre="Multiplicador de XP", desc="Ganancia de XP +20%",
        aplicar = function() jugador.xpMultiplicador = (jugador.xpMultiplicador or 1.0) * 1.2 end},
    -- Mejoras de Dash
    {id="dash_carga", nombre="Propulsor Dual", desc="+1 Carga de Dash",
        aplicar = function() 
            jugador.dashCargasMax = jugador.dashCargasMax + 1
            jugador.dashCargas = jugador.dashCargasMax
        end},
    {id="dash_cooldown", nombre="Recarga Rápida", desc="Cooldown Dash -10%",
        aplicar = function() 
            jugador.dashCooldownMax = jugador.dashCooldownMax * 0.90
        end},
    {id="dash_dano", nombre="Dash Devastador", desc="Dash hace 50 de daño",
        aplicar = function() 
            jugador.dashDano = jugador.dashDano + 50
        end},
    {id="dash_dano_up", nombre="Impulso Letal", desc="Daño Dash x2",
        req = function() return jugador.dashDano > 0 end,
        aplicar = function() 
            jugador.dashDano = jugador.dashDano * 2
        end},
}

-- Sinergias
upgrades.sinergias = {
    {
        nombre="Tormenta Eléctrica", 
        desc="Rayo continuo que salta entre enemigos.",
        reqTexto="Láser Nv5 + Rayo Nv5",
        req = function() return stats.laser.nivel >= 5 and stats.rayo.nivel >= 5 end,
        aplicar = function() 
            stats.laser.saltos = 5
            stats.laser.alcanceSalto = 200
            stats.laser.dano = stats.laser.dano * 1.5
        end
    },
    {
        nombre="Ráfaga Devastadora", 
        desc="Pistola dispara perdigones explosivos.",
        reqTexto="Pistola Nv5 + Escopeta Nv5",
        req = function() return stats.pistola.nivel >= 5 and stats.escopeta.nivel >= 5 end,
        aplicar = function() 
            stats.pistola.perdigones = 6
            stats.pistola.dispersion = 0.4
            stats.pistola.dano = stats.pistola.dano * 1.3
        end
    },
    {
        nombre="Misiles Explosivos", 
        desc="Misiles con radio de explosión masivo.",
        reqTexto="Misil Nv5 + Aura Nv5",
        req = function() return stats.misil.nivel >= 5 and stats.aura.nivel >= 5 end,
        aplicar = function() 
            stats.misil.areaExplosion = 150
            stats.misil.danoArea = stats.aura.dano * 2
        end
    },
    {
        nombre="Satélites de Rayos", 
        desc="Orbitales disparan rayos eléctricos.",
        reqTexto="Orbital Nv5 + Rayo Nv5",
        req = function() return stats.orbital.nivel >= 5 and stats.rayo.nivel >= 5 end,
        aplicar = function()
            stats.orbital.disparaRayos = true
            stats.orbital.dano = stats.orbital.dano * 1.5
        end
    },
    {
        nombre="Láser Circular", 
        desc="Láser gira permanentemente alrededor.",
        reqTexto="Aura Nv5 + Láser Nv5",
        req = function() return stats.aura.nivel >= 5 and stats.laser.nivel >= 5 end,
        aplicar = function()
            stats.laser.circular = true
            stats.laser.anguloCircular = 0
            stats.laser.dano = stats.laser.dano * 1.3
        end
    },
    {
        nombre="Arsenal Completo", 
        desc="Todas las armas básicas +50% daño.",
        reqTexto="Pistola Nv3 + Aura Nv3 + Orbital Nv3",
        req = function() return stats.pistola.nivel >= 3 and stats.aura.nivel >= 3 and stats.orbital.nivel >= 3 end,
        aplicar = function()
            stats.pistola.dano = stats.pistola.dano * 1.5
            stats.aura.dano = stats.aura.dano * 1.5
            stats.orbital.dano = stats.orbital.dano * 1.5
        end
    },
    {
        nombre="Escopeta Explosiva", 
        desc="Perdigones explotan al impactar.",
        reqTexto="Escopeta Nv5 + Misil Nv3",
        req = function() return stats.escopeta.nivel >= 5 and stats.misil.nivel >= 3 end,
        aplicar = function()
            stats.escopeta.explosiva = true
            stats.escopeta.dano = stats.escopeta.dano * 1.4
        end
    },
    {
        nombre="Aura Orbital", 
        desc="Orbitales dejan rastro de aura dañina.",
        reqTexto="Orbital Nv5 + Aura Nv5",
        req = function() return stats.orbital.nivel >= 5 and stats.aura.nivel >= 5 end,
        aplicar = function()
            stats.orbital.aura = true
            stats.orbital.auraDano = stats.aura.dano * 0.5
        end
    },
    {
        nombre="Infierno Congelado", 
        desc="Llamas eléctricas que paralizan.",
        reqTexto="Lanzallamas Nv5 + Rayo Nv5",
        req = function() return stats.flamethrower.nivel >= 5 and stats.rayo.nivel >= 5 end,
        aplicar = function()
            stats.flamethrower.electrico = true
            stats.flamethrower.dano = stats.flamethrower.dano * 1.6
        end
    },
    {
        nombre="Apocalipsis", 
        desc="Bombardeo masivo automático.",
        reqTexto="Bomba Nv5 + Misil Nv5",
        req = function() return stats.bomba.nivel >= 5 and stats.misil.nivel >= 5 end,
        aplicar = function()
            stats.bomba.cantidad = 3
            stats.bomba.cooldown = stats.bomba.cooldown * 0.5
            stats.bomba.dano = stats.bomba.dano * 1.5
        end
    },
    {
        nombre="Tormenta de Acero", 
        desc="Lluvia infinita de shurikens.",
        reqTexto="Shuriken Nv5 + Orbital Nv5",
        req = function() return stats.shuriken.nivel >= 5 and stats.orbital.nivel >= 5 end,
        aplicar = function()
            stats.shuriken.cantidad = stats.shuriken.cantidad + 5
            stats.shuriken.cooldown = stats.shuriken.cooldown * 0.6
        end
    },
    {
        nombre="Caos Total", 
        desc="Todas las armas +200% daño global.",
        reqTexto="TODAS las armas a Nivel 5",
        req = function() 
            return stats.pistola.nivel >= 5 and stats.aura.nivel >= 5 and stats.orbital.nivel >= 5 
                and stats.laser.nivel >= 5 and stats.misil.nivel >= 5 and stats.escopeta.nivel >= 5
                and stats.rayo.nivel >= 5 and stats.flamethrower.nivel >= 5
        end,
        aplicar = function()
            jugador.multiplicadorDano = jugador.multiplicadorDano * 3
            jugador.multiplicadorDanoBase = jugador.multiplicadorDanoBase * 3
        end
    },
    {
        nombre="Boomerang Estático", 
        desc="Boomerang aturde a los enemigos.",
        reqTexto="Boomerang Nv5 + Rayo Nv5",
        req = function() return stats.boomerang.nivel >= 5 and stats.rayo.nivel >= 5 end,
        aplicar = function() 
            stats.boomerang.electrico = true
            stats.boomerang.dano = stats.boomerang.dano * 1.5
        end
    },
    {
        nombre="Horizonte de Sucesos", 
        desc="Agujeros negros explotan al finalizar.",
        reqTexto="Agujero Nv5 + Bomba Nv5",
        req = function() return stats.agujero.nivel >= 5 and stats.bomba.nivel >= 5 end,
        aplicar = function() 
            stats.agujero.nova = true
            stats.agujero.radio = stats.agujero.radio * 1.5
        end
    },
}

-- Generar opciones de level up
function upgrades.generarOpciones()
    opciones = {}
    local posibles = {}
    
    -- Primero verificar sinergias
    for _, sin in ipairs(upgrades.sinergias) do
        if sin.req() and not sin.aplicada then
            table.insert(opciones, {
                nombre = sin.nombre .. " [SINERGIA]",
                desc = sin.desc,
                aplicar = function()
                    sin.aplicar()
                    sin.aplicada = true
                end
            })
        end
    end
    
    -- Luego añadir mejoras normales
    for _, item in ipairs(upgrades.catalogo) do
        local cumple = true
        if item.req and not item.req() then cumple = false end
        if cumple then table.insert(posibles, item) end
    end
    
    while #opciones < 3 and #posibles > 0 do
        local idx = math.random(#posibles)
        table.insert(opciones, posibles[idx])
        table.remove(posibles, idx)
    end
    
    seleccion = 1
    rerollDisponible = true
end

return upgrades
