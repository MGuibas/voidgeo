local ancho, alto
local camara = {x=0, y=0}

-- Cargar módulos
local upgrades = require("src.upgrades")
local enemies = require("src.enemies")
local weapons = require("src.weapons")
local entities = require("src.entities")

-- SISTEMA DE "JUICE" (Sensación de juego) - GLOBAL para módulos
juice = {
    freeze = 0, -- Hitstop
    flashPlayer = 0, -- Flash cuando recibe daño
    shakeX = 0,
    shakeY = 0,
    shakeMagnitude = 0
}

-- Funciones auxiliares (deben estar antes de usarse)
function lerp(a, b, t) return a + (b - a) * t end
function distancia(x1, y1, x2, y2) return math.sqrt((x2-x1)^2 + (y2-y1)^2) end

-- SONIDOS PROCEDURALES
function generarSonidoCombo(nivel)
    local sampleRate = 22050
    local duration = 0.15
    local samples = math.floor(sampleRate * duration)
    local data = love.sound.newSoundData(samples, sampleRate, 16, 1)
    local baseFreq = 600 + (nivel * 100)
    for i=0, samples-1 do
        local t = i / sampleRate
        data:setSample(i, math.sin(2 * math.pi * baseFreq * t) * (1 - t/duration) * 0.25)
    end
    return love.audio.newSource(data)
end



function generarSonido(tipo)
    local sampleRate = 22050
    local duration = 0.1
    if tipo == "disparo" then
        duration = 0.08
        local samples = math.floor(sampleRate * duration)
        local data = love.sound.newSoundData(samples, sampleRate, 16, 1)
        for i=0, samples-1 do
            local t = i / sampleRate
            local freq = 800 - t * 600
            data:setSample(i, math.sin(2 * math.pi * freq * t) * (1 - t/duration) * 0.3)
        end
        return love.audio.newSource(data)
    elseif tipo == "hit" then
        duration = 0.05
        local samples = math.floor(sampleRate * duration)
        local data = love.sound.newSoundData(samples, sampleRate, 16, 1)
        for i=0, samples-1 do
            data:setSample(i, (math.random() * 2 - 1) * 0.2 * (1 - i/samples))
        end
        return love.audio.newSource(data)
    elseif tipo == "explosion" then
        duration = 0.15
        local samples = math.floor(sampleRate * duration)
        local data = love.sound.newSoundData(samples, sampleRate, 16, 1)
        for i=0, samples-1 do
            data:setSample(i, (math.random() * 2 - 1) * 0.4 * (1 - i/samples))
        end
        return love.audio.newSource(data)
    elseif tipo == "levelup" then
        duration = 0.3
        local samples = math.floor(sampleRate * duration)
        local data = love.sound.newSoundData(samples, sampleRate, 16, 1)
        for i=0, samples-1 do
            local t = i / sampleRate
            local freq = 400 + t * 400
            data:setSample(i, math.sin(2 * math.pi * freq * t) * (1 - t/duration) * 0.3)
        end
        return love.audio.newSource(data)
    elseif tipo == "coin" then
        duration = 0.1
        local samples = math.floor(sampleRate * duration)
        local data = love.sound.newSoundData(samples, sampleRate, 16, 1)
        for i=0, samples-1 do
            local t = i / sampleRate
            data:setSample(i, math.sin(2 * math.pi * 1200 * t) * (1 - t/duration) * 0.2)
        end
        return love.audio.newSource(data)
    end
end

function love.load()
    -- Pantalla de carga inicial
    tiempoInicial = 0
    cargaCompleta = false
    orientacionFijada = false
    
    ancho, alto = love.graphics.getDimensions()
    -- Paleta de Colores "Cyberpunk" basada en la imagen
    ui = {
        bg = {0.05, 0.05, 0.1},        -- Fondo muy oscuro
        sidebar = {0.02, 0.02, 0.05},  -- Barra lateral casi negra
        accent = {0, 0.94, 1},         -- Cyan Neon (Color principal)
        accent2 = {0, 1, 0.5},         -- Verde Neon (Botón Jugar)
        text = {0.9, 0.9, 0.9},        -- Texto blanco/gris
        textDim = {0.5, 0.5, 0.6},     -- Texto deshabilitado
        barWidth = 80                  -- Ancho de la barra lateral
    }
    fuentes = {
        peque = love.graphics.newFont(12),
        normal = love.graphics.newFont(16),
        grande = love.graphics.newFont(24),
        titulo = love.graphics.newFont(30)
    }

    -- Configuración de Niveles (Stages)
    listaNiveles = {
        {
            id = 1, 
            nombre = "CIUDAD NEÓN", 
            -- Color de fondo, Color de Grid, Color de Partículas
            colores = {bg={0.05, 0.05, 0.1}, grid={0.15, 0.15, 0.35}, part={0, 1, 1}},
            difMult = 1.0, -- Dificultad base
            tiempoMeta = 600 -- 10 minutos para desbloquear el siguiente
        },
        {
            id = 2, 
            nombre = "DESIERTO ROJO", 
            colores = {bg={0.1, 0.05, 0.02}, grid={0.3, 0.1, 0.05}, part={1, 0.5, 0}},
            difMult = 1.5, -- 50% más difícil (más vida/daño enemigos)
            tiempoMeta = 900
        },
        {
            id = 3, 
            nombre = "EL VACÍO", 
            colores = {bg={0.0, 0.0, 0.02}, grid={0.2, 0.0, 0.3}, part={0.5, 0, 1}},
            difMult = 2.5, -- Muy difícil
            tiempoMeta = 1200
        }
    }

    -- Variable global para saber cuál jugamos
    nivelSeleccionado = 1

    love.graphics.setFont(fuentes.normal)
    iconosMenu = {"PLAY", "UPG", "LOGRO", "RANK", "SHOP", "SET"}
    margenX = 20
    margenY = 20
    math.randomseed(os.time())
    love.graphics.setFont(love.graphics.newFont(16))
    
    -- Generar sonidos
    sonidos = {
        disparo = generarSonido("disparo"),
        hit = generarSonido("hit"),
        explosion = generarSonido("explosion"),
        levelup = generarSonido("levelup"),
        coin = generarSonido("coin"),
        combo2 = generarSonidoCombo(1),
        combo5 = generarSonidoCombo(2),
        combo10 = generarSonidoCombo(3)
    }
    
    -- Cargar datos guardados
    cargarDatos()
    
    -- Aplicar zoom guardado
    zoomJuego = datosGuardados.zoomJuego or 1.0
    
    estado = "menu"
    menuTab = 1
    scrollLogros = 0
    scrollPausa = 0
    scrollAjustes = 0
    scrollMejoras = 0
    scrollJugar = 0
    scrollRecords = 0
    scrollTienda = 0
    lootboxAbriendo = false
    lootboxTimer = 0
    lootboxSkinGanada = nil
    tiempoJuego = 0
    dificultadSeleccionada = 2 -- 1=Fácil, 2=Normal, 3=Difícil, 4=Muy Difícil
    dificultad = 1
    enemigosMatados = 0
    danoTotal = 0
    monedasPartida = 0
    
    jugador = {
        x = 0, y = 0,
        vx = 0, vy = 0,
        velocidad = 200,
        velocidadBase = 200,
        vida = 80, vidaMax = 80,
        imang = 100,
        xp = 0, nivel = 1, xpSiguiente = 20,
        angulo = 0,
        escalaX = 1, escalaY = 1,
        multiplicadorDano = 1.0,
        multiplicadorDanoBase = 1.0,
        regeneracion = 0,
        armadura = 0,
        invencible = 0,
        dashInvencible = 0,
        escudo = 0,
        critico = 0,
        dashCooldown = 0,
        dashDuracion = 0,
        dashDireccionX = 0,
        dashDireccionY = 0,
        dashCargas = 1,
        dashCargasMax = 1,
        dashDano = 0,
        dashCooldownMax = 4.0,
        trail = {},
        lastX = 0,
        lastY = 0
    }
    
    combo = {
        kills = 0,
        multiplicador = 1.0,
        timer = 0,
        tiempoMax = 3.0,
        animScale = 1.0,
        lastLevel = 0,
        showText = false,
        textTimer = 0
    }
    
    -- Indicadores de daño direccional
    danoIndicadores = {}
    
    -- Generar misiones diarias
    generarMisionesDiarias()
    
    stats = {
        pistola = { nivel = 1, dano = 8, cooldown = 0.7, velocidad = 500, cantidad = 1, dispersiones = 0, timer = 0 },
        aura =    { nivel = 0, dano = 4,  cooldown = 0.8, radio = 80, timer = 0 },
        orbital = { nivel = 0, dano = 10, velocidad = 3, cantidad = 0, angulo = 0, distancia = 100 },
        laser =   { nivel = 0, dano = 2, alcance = 250, ancho = 6, timer = 0 },
        misil =   { nivel = 0, dano = 20, cooldown = 2.5, velocidad = 220, cantidad = 1, timer = 0 },
        escopeta = { nivel = 0, dano = 4, cooldown = 1.2, perdigones = 6, alcance = 130, timer = 0 },
        rayo =    { nivel = 0, dano = 10, cooldown = 3.0, saltos = 3, alcance = 180, timer = 0 },
        flamethrower = { nivel = 0, dano = 15, cooldown = 1.8, alcance = 180, ancho = 45, timer = 0 },
        bomba =   { nivel = 0, dano = 35, cooldown = 4.0, radio = 120, timer = 0 },
        drone =   { nivel = 0, dano = 6, cooldown = 0.5, cantidad = 0, drones = {}, timer = 0 },
        shuriken = { nivel = 0, dano = 12, cooldown = 1.5, cantidad = 3, velocidad = 400, timer = 0 },
        cadena =  { nivel = 0, dano = 8, cooldown = 2.0, saltos = 999, timer = 0 },
        tornado = { nivel = 0, dano = 1, cooldown = 0.3, radio = 150, velocidad = 2, angulo = 0, timer = 0 },
        espada =  { nivel = 0, dano = 25, velocidad = 4, cantidad = 0, angulo = 0, distancia = 120 },
        boomerang = { nivel = 0, dano = 15, cooldown = 1.2, velocidad = 400, alcance = 300, cantidad = 1, timer = 0, proyectiles = {} },
        agujero = { nivel = 0, dano = 1, cooldown = 6.0, duracion = 3.0, radio = 100, timer = 0, activos = {} }
    }
    
    balas = {}
    balasEnemigas = {}
    misiles = {}
    enemigos = {}
    gemas = {}
    powerups = {}
    textos = {}
    particulas = {}
    rayos = {}
    llamas = {}
    bombas = {}
    shurikens = {}
    cofres = {}
    cadenas = {}
    tornados = {}
    espadas = {}
    
    -- Sistema de oleadas
    oleada = {
        activa = false,
        timer = 150,
        aviso = 0,
        enemigosRestantes = 0,
        intervalo = 150
    }
    
    -- Sistema de eventos aleatorios
    eventos = {
        activo = false,
        tipo = nil,
        timer = 0,
        duracion = 0,
        nextEvento = 90,
        meteoros = {},
        gigantes = {}
    }
    
    -- Modo desarrollador
    modoDev = false
    
    -- Sistema de zoom/escala para móvil
    escalaUI = 1.0
    if not zoomJuego then zoomJuego = 1.0 end
    
    -- Controles táctiles
    touch = {
        joystick = {x = 120, y = alto - 120, radio = 80, activo = false, touchId = nil, dx = 0, dy = 0},
        btnDash = {x = ancho - 100, y = alto - 120, radio = 50, activo = false, touchId = nil},
        btnPausa = {x = ancho - 50, y = 50, radio = 30},
        scroll = {activo = false, touchId = nil, startY = 0, offsetY = 0, moved = false}
    }
    
    -- Aplicar mejoras permanentes
    aplicarMejorasPermanentes()
    
    timerSpawn = 0
    opciones = {}
    seleccion = 1
    rerollDisponible = true
    
    -- Catálogo y sinergias ahora en módulos
    catalogo = upgrades.catalogo
    sinergias = upgrades.sinergias
    
    -- LOGROS
    logros = {
        {id="primera_sangre", nombre="Primera Sangre", desc="Mata tu primer enemigo", req=function() return datosGuardados.stats.enemigosTotal >= 1 end},
        {id="cazador", nombre="Cazador", desc="Mata 50 enemigos", req=function() return datosGuardados.stats.enemigosTotal >= 50 end},
        {id="asesino", nombre="Asesino", desc="Mata 100 enemigos", req=function() return datosGuardados.stats.enemigosTotal >= 100 end},
        {id="masacre", nombre="Masacre", desc="Mata 500 enemigos", req=function() return datosGuardados.stats.enemigosTotal >= 500 end},
        {id="exterminador", nombre="Exterminador", desc="Mata 1000 enemigos", req=function() return datosGuardados.stats.enemigosTotal >= 1000 end},
        {id="genocida", nombre="Genocida", desc="Mata 5000 enemigos", req=function() return datosGuardados.stats.enemigosTotal >= 5000 end},
        {id="principiante", nombre="Principiante", desc="Sobrevive 2 minutos", req=function() return datosGuardados.stats.mejorTiempo >= 120 end},
        {id="superviviente", nombre="Superviviente", desc="Sobrevive 5 minutos", req=function() return datosGuardados.stats.mejorTiempo >= 300 end},
        {id="veterano", nombre="Veterano", desc="Sobrevive 10 minutos", req=function() return datosGuardados.stats.mejorTiempo >= 600 end},
        {id="leyenda", nombre="Leyenda", desc="Sobrevive 15 minutos", req=function() return datosGuardados.stats.mejorTiempo >= 900 end},
        {id="inmortal", nombre="Inmortal", desc="Sobrevive 20 minutos", req=function() return datosGuardados.stats.mejorTiempo >= 1200 end},
        {id="nivel_5", nombre="Novato", desc="Alcanza nivel 5", req=function() return datosGuardados.stats.mejorNivel >= 5 end},
        {id="nivel_10", nombre="Poderoso", desc="Alcanza nivel 10", req=function() return datosGuardados.stats.mejorNivel >= 10 end},
        {id="nivel_15", nombre="Experto", desc="Alcanza nivel 15", req=function() return datosGuardados.stats.mejorNivel >= 15 end},
        {id="nivel_20", nombre="Imparable", desc="Alcanza nivel 20", req=function() return datosGuardados.stats.mejorNivel >= 20 end},
        {id="nivel_30", nombre="Dios de la Guerra", desc="Alcanza nivel 30", req=function() return datosGuardados.stats.mejorNivel >= 30 end},
        {id="ahorrador", nombre="Ahorrador", desc="Acumula 1000 monedas", req=function() return datosGuardados.monedas >= 1000 end},
        {id="rico", nombre="Rico", desc="Acumula 5000 monedas", req=function() return datosGuardados.monedas >= 5000 end},
        {id="millonario", nombre="Millonario", desc="Acumula 10000 monedas", req=function() return datosGuardados.monedas >= 10000 end},
        {id="primera_partida", nombre="Primera Partida", desc="Juega tu primera partida", req=function() return datosGuardados.stats.partidasJugadas >= 1 end},
        {id="dedicado", nombre="Dedicado", desc="Juega 10 partidas", req=function() return datosGuardados.stats.partidasJugadas >= 10 end},
        {id="adicto", nombre="Adicto", desc="Juega 50 partidas", req=function() return datosGuardados.stats.partidasJugadas >= 50 end},
        {id="coleccionista", nombre="Coleccionista", desc="Juega 100 partidas", req=function() return datosGuardados.stats.partidasJugadas >= 100 end},
    }
    
    scrollLogros = 0
    
    -- Sinergias ahora en módulos
    
    -- Catálogo de skins con STATS (Clases)
    skins = {
        {id="default", nombre="Recluta", costo=0, tipo="basica",
            desc="Equilibrado. Bueno para empezar.",
            bonus = {}},
        {id="roja", nombre="Berserker", costo=1500, tipo="fuego",
            desc="Alto Daño, Poca Vida.",
            bonus = {dano = 0.3, vida = -20}},
        {id="verde", nombre="Bio-Tanque", costo=1500, tipo="organica",
            desc="Mucha Vida y Regen, Lento.",
            bonus = {vida = 50, regeneracion = 2, velocidad = -40}},
        {id="dorada", nombre="Comandante", costo=2500, tipo="dorada",
            desc="Gana más experiencia y dinero.",
            bonus = {xp = 0.3, imang = 100}},
        {id="morada", nombre="Espectro", costo=3000, tipo="fantasma",
            desc="Intocable. Alta esquiva y velocidad.",
            bonus = {velocidad = 60, dashCooldown = -1.0}},
        {id="arcoiris", nombre="Dios Cósmico", costo=10000, tipo="arcoiris",
            desc="Poder ilimitado.",
            bonus = {dano = 0.5, velocidad = 50, vida = 50, cooldown = -0.2}},
    }
    
    -- Catálogo de armas desbloqueables
    armasCompra = {
        {id="laser", nombre="Láser", costo=200, desc="Rayo continuo de energía"},
        {id="misil", nombre="Misiles", costo=250, desc="Proyectiles teledirigidos"},
        {id="escopeta", nombre="Escopeta", costo=150, desc="Disparo de perdigones"},
        {id="rayo", nombre="Rayo", costo=300, desc="Electricidad que salta"},
        {id="flamethrower", nombre="Lanzallamas", costo=250, desc="Fuego continuo"},
        {id="bomba", nombre="Bombas", costo=400, desc="Explosiones masivas"},
        {id="drone", nombre="Drones", costo=300, desc="Compañeros autónomos"},
        {id="shuriken", nombre="Shurikens", costo=200, desc="Estrellas giratorias"},
        {id="cadena", nombre="Cadena", costo=500, desc="Relámpagos infinitos"},
        {id="tornado", nombre="Tornado", costo=450, desc="Vórtice devastador"},
        {id="espada", nombre="Espadas", costo=600, desc="Hojas orbitales gigantes"},
        {id="boomerang", nombre="Boomerang", costo=550, desc="Proyectil que va y vuelve"},
        {id="agujero", nombre="Agujero Negro", costo=800, desc="Vórtice de gravedad masiva"},
    }
    -- Configuración UI
    anchoMenu = 90 -- Ancho de la barra lateral
    colorTema = {0, 1, 1} -- Color principal cyan neón
    
    -- Iconos simples para el menú (se dibujarán con código)
    iconosMenu = {"PLAY", "UPG", "LOGRO", "RANK", "SHOP", "SET"}
    
    -- Inicializar tabla de cadáveres
    cadaveres = {}
end

function finalizarPartida()
    estado = "gameover"
    
    -- 1. Guardar estadísticas básicas
    datosGuardados.stats.mejorTiempo = math.max(datosGuardados.stats.mejorTiempo, tiempoJuego)
    datosGuardados.stats.mejorNivel = math.max(datosGuardados.stats.mejorNivel, jugador.nivel)
    local monedasGanadas = calcularMonedas()
    datosGuardados.monedas = datosGuardados.monedas + monedasGanadas
    
    -- 2. LÓGICA DE DESBLOQUEO DE NIVEL
    local nivelJugado = listaNiveles[nivelSeleccionado]
    local nuevoDesbloqueo = false

    -- Si estamos jugando el último nivel que tenemos desbloqueado...
    if nivelSeleccionado == datosGuardados.nivelMaximoDesbloqueado then
        -- ...y aguantamos más del tiempo requerido...
        if tiempoJuego >= nivelJugado.tiempoMeta then
            -- ...y no es el último nivel del juego...
            if datosGuardados.nivelMaximoDesbloqueado < #listaNiveles then
                -- ¡DESBLOQUEAMOS EL SIGUIENTE!
                datosGuardados.nivelMaximoDesbloqueado = datosGuardados.nivelMaximoDesbloqueado + 1
                nuevoDesbloqueo = true
            end
        end
    end
    
    -- 3. Mensaje visual para el Game Over (lo usaremos en draw)
    mensajeGameOver = nuevoDesbloqueo and "¡NUEVO NIVEL DESBLOQUEADO!" or nil

    verificarLogros()
    agregarALeaderboard()
    guardarDatos() -- Importante guardar aquí
end

-- SISTEMA DE GUARDADO
function generarMisionesDiarias()
    local hoy = os.date("%Y-%m-%d")
    
    -- Si es un nuevo día, resetear misiones
    if datosGuardados.ultimoDiaMisiones ~= hoy then
        datosGuardados.ultimoDiaMisiones = hoy
        datosGuardados.misionesCompletadas = {}
        guardarDatos()
    end
    
    -- Pool de misiones posibles
    local poolMisiones = {
        {tipo="kills", objetivo=50, recompensa=500, nombre="Mata 50 enemigos"},
        {tipo="kills", objetivo=100, recompensa=800, nombre="Mata 100 enemigos"},
        {tipo="tiempo", objetivo=300, recompensa=300, nombre="Sobrevive 5 minutos"},
        {tipo="tiempo", objetivo=600, recompensa=600, nombre="Sobrevive 10 minutos"},
        {tipo="nivel", objetivo=10, recompensa=400, nombre="Alcanza nivel 10"},
        {tipo="nivel", objetivo=15, recompensa=700, nombre="Alcanza nivel 15"},
        {tipo="nivel", objetivo=20, recompensa=1000, nombre="Alcanza nivel 20"}
    }
    
    -- Usar fecha como semilla para generar misiones consistentes cada día
    local seed = 0
    for i = 1, #hoy do
        seed = seed + string.byte(hoy, i)
    end
    math.randomseed(seed)
    
    -- Seleccionar 3 misiones aleatorias
    misionesDiarias = {}
    local usadas = {}
    for i = 1, 3 do
        local idx
        repeat
            idx = math.random(#poolMisiones)
        until not usadas[idx]
        usadas[idx] = true
        
        local mision = poolMisiones[idx]
        table.insert(misionesDiarias, {
            tipo = mision.tipo,
            objetivo = mision.objetivo,
            progreso = 0,
            recompensa = mision.recompensa,
            nombre = mision.nombre,
            completada = datosGuardados.misionesCompletadas[i] or false
        })
    end
    
    -- Restaurar semilla aleatoria
    math.randomseed(os.time())
end

function cargarDatos()
    -- 1. Definir valores por defecto
    local defaults = {
        monedas = 0,
        mejoras = {dano = 0, xp = 0, velocidad = 0, vida = 0, regeneracion = 0, critico = 0},
        stats = {partidasJugadas = 0, enemigosTotal = 0, mejorTiempo = 0, mejorNivel = 0},
        logrosDesbloqueados = {},
        leaderboard = {},
        zoomJuego = 1.0,
        skinsDesbloqueadas = {"default"},
        skinActual = "default",
        armasDesbloqueadas = {
                    "pistola", "aura", "laser", "rayo", "flamethrower"
                },        
        ultimoDiaMisiones = os.date("%Y-%m-%d"),
        misionesCompletadas = {},
        
        -- ¡¡¡AÑADE ESTO AQUÍ!!!
        nivelMaximoDesbloqueado = 1 
    }


    

    -- 2. Cargar archivo
    if not love.filesystem.getInfo("save.lua") then
        datosGuardados = defaults
        guardarDatos()
    else
        local chunk, err = love.filesystem.load("save.lua")
        if chunk then
            datosGuardados = chunk()
            -- Rellenar claves faltantes (merge)
            for k, v in pairs(defaults) do
                if datosGuardados[k] == nil then
                    datosGuardados[k] = v
                end
            end
        else
            -- Si el archivo está corrupto, reiniciar
            print("Error cargando save:", err)
            datosGuardados = defaults
            guardarDatos()
        end
    end
    
    -- ==========================================
    -- BLOQUE DE SEGURIDAD: SIEMPRE DESBLOQUEAR DEFAULT
    -- ==========================================
    if not datosGuardados.skinsDesbloqueadas then
        datosGuardados.skinsDesbloqueadas = {"default"}
    else
        -- Recorremos la lista para ver si "default" está ahí
        local tieneDefault = false
        for _, id in ipairs(datosGuardados.skinsDesbloqueadas) do
            if id == "default" then 
                tieneDefault = true 
                break 
            end
        end
        
        -- Si no la encontramos, la insertamos a la fuerza
        if not tieneDefault then
            table.insert(datosGuardados.skinsDesbloqueadas, "default")
        end
    end
    
    -- Seguridad extra: Si la skin equipada no existe o es nil, poner default
    if not datosGuardados.skinActual then
        datosGuardados.skinActual = "default"
    end

    -- AL FINAL DE LA FUNCIÓN, AÑADE ESTO POR SEGURIDAD:
    if not datosGuardados.nivelMaximoDesbloqueado then
        datosGuardados.nivelMaximoDesbloqueado = 1
    end
    datosGuardados.nivelMaximoDesbloqueado = 3
end

function guardarDatos()
    local data = "return " .. serializarTabla(datosGuardados)
    love.filesystem.write("save.lua", data)
end

function serializarTabla(t, indent)
    indent = indent or ""
    local s = "{\n"
    
    -- Detección de array más segura
    local esArray = true
    if #t > 0 then
        -- Si tiene longitud, verificar con ipairs
        for i, v in ipairs(t) do end
    else
        -- Si está vacía o tiene claves no numéricas
        local count = 0
        for k, v in pairs(t) do
            count = count + 1
            if type(k) ~= "number" or k ~= count then
                esArray = false
                break
            end
        end
        if count == 0 then esArray = false end
    end

    if esArray then
        -- Serializar como array (lista simple)
        for i, v in ipairs(t) do
            s = s .. indent .. "  "
            if type(v) == "table" then
                s = s .. serializarTabla(v, indent .. "  ")
            elseif type(v) == "string" then
                s = s .. string.format("%q", v)
            else
                s = s .. tostring(v)
            end
            s = s .. ",\n"
        end
    else
        -- Serializar como tabla con claves (Diccionario)
        for k, v in pairs(t) do
            -- Manejar claves numéricas y de texto por separado
            local keyStr
            if type(k) == "number" then
                keyStr = "[" .. k .. "]"
            else
                keyStr = "[" .. string.format("%q", k) .. "]"
            end

            s = s .. indent .. "  " .. keyStr .. " = "
            if type(v) == "table" then
                s = s .. serializarTabla(v, indent .. "  ")
            elseif type(v) == "string" then
                s = s .. string.format("%q", v)
            else
                s = s .. tostring(v)
            end
            s = s .. ",\n"
        end
    end
    return s .. indent .. "}"
end

function aplicarMejorasPermanentes()
    jugador.multiplicadorDanoBase = 1.0 + (datosGuardados.mejoras.dano * 0.1)
    jugador.multiplicadorDano = jugador.multiplicadorDanoBase
    jugador.velocidadBase = 200 + (datosGuardados.mejoras.velocidad * 10)
    jugador.velocidad = jugador.velocidadBase
    jugador.vidaMax = 80 + (datosGuardados.mejoras.vida * 10)
    jugador.vida = jugador.vidaMax
    jugador.regeneracion = datosGuardados.mejoras.regeneracion * 0.5
    jugador.critico = datosGuardados.mejoras.critico * 0.03
end

function calcularMonedas()
    local monedas = 0
    monedas = monedas + math.floor(tiempoJuego / 10)
    monedas = monedas + math.floor(enemigosMatados / 2)
    monedas = monedas + (jugador.nivel * 5)
    return monedas
end

function verificarLogros()
    for _, logro in ipairs(logros) do
        if not datosGuardados.logrosDesbloqueados[logro.id] and logro.req() then
            datosGuardados.logrosDesbloqueados[logro.id] = true
            table.insert(textos, {x=ancho/2, y=alto/2, txt="¡LOGRO: " .. logro.nombre .. "!", vida=3, vy=-20})
            datosGuardados.monedas = datosGuardados.monedas + 100
        end
    end
end

function love.resize(w, h)
    -- Actualizar dimensiones cuando cambia el tamaño
    if cargaCompleta then
        ancho, alto = w, h
        
        -- Reajustar controles táctiles
        if touch then
            touch.joystick.y = alto - 120
            touch.btnDash.x = ancho - 100
            touch.btnDash.y = alto - 120
            touch.btnPausa.x = ancho - 50
        end
    end
end

function love.textinput(t)
    if editandoNombre and #nombreTemp < 12 then
        nombreTemp = nombreTemp .. t
    end
end

function love.keypressed(key)
    -- Activar modo desarrollador con F3
    if key == "f3" then
        modoDev = not modoDev
        table.insert(textos, {x=ancho/2, y=alto/2, txt="Modo Dev: " .. (modoDev and "ON" or "OFF"), vida=2, vy=-30})
    end
    
    -- Comandos de desarrollador
    if modoDev and estado == "jugando" then
        if key == "f1" then -- Subir nivel
            jugador.nivel = jugador.nivel + 1
            generarOpcionesLevelUp()
            estado = "levelup"
        elseif key == "f2" then -- Vida completa
            jugador.vida = jugador.vidaMax
        elseif key == "f4" then -- +1000 monedas
            datosGuardados.monedas = datosGuardados.monedas + 1000
            monedasPartida = monedasPartida + 1000
        elseif key == "f5" then -- Spawn cofre
            table.insert(cofres, {x=jugador.x + 50, y=jugador.y, abierto=false})
        elseif key == "f6" then -- Matar todos los enemigos
            for i=#enemigos,1,-1 do
                table.insert(gemas, {x=enemigos[i].x, y=enemigos[i].y, valor=enemigos[i].xp, magnet=false})
                table.remove(enemigos, i)
            end
        elseif key == "f7" then -- Activar todas las armas nivel 5
            for nombre, arma in pairs(stats) do
                if type(arma) == "table" and arma.nivel then
                    arma.nivel = 5
                    if nombre == "orbital" then arma.cantidad = 3 end
                    if nombre == "drone" then arma.cantidad = 3 end
                end
            end
        elseif key == "f8" then -- Activar todas las sinergias
            for _, sin in ipairs(sinergias) do
                if not sin.aplicada then
                    sin.aplicar()
                    sin.aplicada = true
                end
            end
        elseif key == "f9" then -- Iniciar oleada
            iniciarOleada()
        elseif key == "f10" then -- God mode toggle
            jugador.invencible = jugador.invencible > 0 and 0 or 999999
            table.insert(textos, {x=jugador.x, y=jugador.y-30, txt="God Mode: " .. (jugador.invencible > 0 and "ON" or "OFF"), vida=2, vy=-40})
        elseif key == "f11" then -- Super daño
            jugador.multiplicadorDano = jugador.multiplicadorDano * 2
            table.insert(textos, {x=jugador.x, y=jugador.y-30, txt="Daño x" .. jugador.multiplicadorDano, vida=2, vy=-40})
        elseif key == "f12" then -- Spawn boss
            spawnEnemigo(9)
        end
    end
    
    -- Pausa
    if key == "escape" or key == "p" then
        if estado == "jugando" then
            estado = "pausa"
        elseif estado == "pausa" then
            estado = "jugando"
        end
    end
    
    -- Salir al menú desde pausa
    if estado == "pausa" and key == "q" then
        estado = "gameover"
        datosGuardados.stats.mejorTiempo = math.max(datosGuardados.stats.mejorTiempo, tiempoJuego)
        datosGuardados.stats.mejorNivel = math.max(datosGuardados.stats.mejorNivel, jugador.nivel)
        monedasPartida = calcularMonedas()
        datosGuardados.monedas = datosGuardados.monedas + monedasPartida
        verificarLogros()
        agregarALeaderboard()
        guardarDatos()
    end
    
    -- Comprar/Revertir mejoras
    if estado == "menu" and menuTab == 2 then
        local idx = tonumber(key)
        if idx then
            if love.keyboard.isDown("r") then
                revertirMejora(idx)
            else
                comprarMejora(idx)
            end
        end
    end
end

function love.gamepadpressed(joystick, button)
    -- Pausa
    if button == "start" then
        if estado == "jugando" then
            estado = "pausa"
        elseif estado == "pausa" then
            estado = "jugando"
        end
    end
    
    -- Salir al menú desde pausa
    if estado == "pausa" and button == "back" then
        estado = "gameover"
        datosGuardados.stats.mejorTiempo = math.max(datosGuardados.stats.mejorTiempo, tiempoJuego)
        datosGuardados.stats.mejorNivel = math.max(datosGuardados.stats.mejorNivel, jugador.nivel)
        monedasPartida = calcularMonedas()
        datosGuardados.monedas = datosGuardados.monedas + monedasPartida
        verificarLogros()
        agregarALeaderboard()
        guardarDatos()
    end
    
    -- Comprar/Revertir mejoras
    if estado == "menu" and menuTab == 2 then
        -- Verificar si se mantiene presionado el botón de revertir (rightshoulder/RB)
        local revertir = joystick:isGamepadDown("rightshoulder")
        
        if button == "x" then
            if revertir then
                revertirMejora(1)
            else
                comprarMejora(1)
            end
        elseif button == "y" then
            if revertir then
                revertirMejora(2)
            else
                comprarMejora(2)
            end
        elseif button == "b" then
            if revertir then
                revertirMejora(3)
            else
                comprarMejora(3)
            end
        end
    end
end

function love.update(dt)
    -- Pantalla de carga y ajuste de orientación
    if not cargaCompleta then
        tiempoInicial = tiempoInicial + dt
        
        -- Forzar orientación horizontal en móvil
        if not orientacionFijada and (love.system.getOS() == "Android" or love.system.getOS() == "iOS") then
            local w, h = love.graphics.getDimensions()
            if h > w then
                love.window.setMode(h, w)
            end
            
            if love.system.getOS() == "Android" then
                pcall(function()
                    love.window.setFullscreen(true, "exclusive")
                end)
            end
            orientacionFijada = true
        end
        
        if tiempoInicial >= 2.0 then
            cargaCompleta = true
            ancho, alto = love.graphics.getDimensions()
            
            -- Reajustar controles táctiles
            touch.joystick.y = alto - 120
            touch.btnDash.x = ancho - 100
            touch.btnDash.y = alto - 120
            touch.btnPausa.x = ancho - 50
        end
        return
    end
    
    if estado == "menu" then
        if not menuInputTimer then menuInputTimer = 0 end
        menuInputTimer = menuInputTimer - dt
        
        -- Actualizar animación lootbox
        if lootboxAbriendo then
            lootboxTimer = lootboxTimer + dt
            if lootboxTimer >= 3.5 then
                lootboxAbriendo = false
                lootboxTimer = 0
                lootboxSkinGanada = nil
            end
            return
        end
        
        if menuInputTimer <= 0 then
            -- Navegación tabs
            local left, right, up, down, ok = false, false, false, false, false
            if love.keyboard.isDown("left") or love.keyboard.isDown("a") then left = true end
            if love.keyboard.isDown("right") or love.keyboard.isDown("d") then right = true end
            if love.keyboard.isDown("up") or love.keyboard.isDown("w") then up = true end
            if love.keyboard.isDown("down") or love.keyboard.isDown("s") then down = true end
            if love.keyboard.isDown("return") or love.keyboard.isDown("space") then ok = true end
            
            for _, joy in ipairs(love.joystick.getJoysticks()) do
                if joy:isGamepadDown("dpleft") or joy:getGamepadAxis("leftx") < -0.5 then left = true end
                if joy:isGamepadDown("dpright") or joy:getGamepadAxis("leftx") > 0.5 then right = true end
                if joy:isGamepadDown("dpup") or joy:getGamepadAxis("lefty") < -0.5 then up = true end
                if joy:isGamepadDown("dpdown") or joy:getGamepadAxis("lefty") > 0.5 then down = true end
                if joy:isGamepadDown("a") then ok = true end
            end
            
            if left then menuTab = math.max(1, menuTab - 1); menuInputTimer = 0.2; scrollLogros = 0; scrollMejoras = 0; scrollAjustes = 0 end
            if right then menuTab = math.min(6, menuTab + 1); menuInputTimer = 0.2; scrollLogros = 0; scrollMejoras = 0; scrollAjustes = 0 end
            
            -- Scroll en jugar
            if menuTab == 1 then
                local maxScroll = math.max(0, 280 - (alto - 260))
                if up then scrollJugar = math.max(0, scrollJugar - 30); menuInputTimer = 0.1 end
                if down then scrollJugar = math.min(maxScroll, scrollJugar + 30); menuInputTimer = 0.1 end
            end
            
            -- Scroll en logros
            if menuTab == 3 then
                local maxScroll = math.max(0, (#logros * 60) - (alto - 200))
                if up then scrollLogros = math.max(0, scrollLogros - 30); menuInputTimer = 0.1 end
                if down then scrollLogros = math.min(maxScroll, scrollLogros + 30); menuInputTimer = 0.1 end
            end
            
            -- Scroll en mejoras
            if menuTab == 2 then
                local maxScroll = math.max(0, 600 - (alto - 200))
                if up then scrollMejoras = math.max(0, scrollMejoras - 30); menuInputTimer = 0.1 end
                if down then scrollMejoras = math.min(maxScroll, scrollMejoras + 30); menuInputTimer = 0.1 end
            end
            
            -- Scroll en records
            if menuTab == 4 then
                local maxScroll = math.max(0, (#datosGuardados.leaderboard * 50) - (alto - 200))
                if up then scrollRecords = math.max(0, scrollRecords - 30); menuInputTimer = 0.1 end
                if down then scrollRecords = math.min(maxScroll, scrollRecords + 30); menuInputTimer = 0.1 end
            end
            
            -- Scroll en records
        if menuTab == 4 then
            local maxScroll = math.max(0, (#datosGuardados.leaderboard * 50) - (alto - 200))
            if up then scrollRecords = math.max(0, scrollRecords - 30); menuInputTimer = 0.1 end
            if down then scrollRecords = math.min(maxScroll, scrollRecords + 30); menuInputTimer = 0.1 end
        end
        
        -- Scroll en ajustes
            if menuTab == 6 then
                local maxScroll = math.max(0, 350 - (alto - 200))
                if up then scrollAjustes = math.max(0, scrollAjustes - 30); menuInputTimer = 0.1 end
                if down then scrollAjustes = math.min(maxScroll, scrollAjustes + 30); menuInputTimer = 0.1 end
            end
            
            -- Scroll en tienda
            if menuTab == 5 then
                local maxScroll = math.max(0, 1800 - (alto - 200))
                if up then scrollTienda = math.max(0, scrollTienda - 30); menuInputTimer = 0.1 end
                if down then scrollTienda = math.min(maxScroll, scrollTienda + 30); menuInputTimer = 0.1 end
            end
            
            if ok and menuTab == 1 then
                iniciarJugadorConClase()
                estado = "jugando"
                datosGuardados.stats.partidasJugadas = datosGuardados.stats.partidasJugadas + 1
            end
        end
        return 
    end
    if estado == "pausa" then
        -- Scroll en pausa
        if not menuInputTimer then menuInputTimer = 0 end
        menuInputTimer = menuInputTimer - dt
        if menuInputTimer <= 0 then
            local up, down = false, false
            if love.keyboard.isDown("up") or love.keyboard.isDown("w") then up = true end
            if love.keyboard.isDown("down") or love.keyboard.isDown("s") then down = true end
            
            for _, joy in ipairs(love.joystick.getJoysticks()) do
                if joy:isGamepadDown("dpup") or joy:getGamepadAxis("lefty") < -0.5 then up = true end
                if joy:isGamepadDown("dpdown") or joy:getGamepadAxis("lefty") > 0.5 then down = true end
            end
            
            local maxScroll = math.max(0, 1200 - (alto - 100))
            if up then scrollPausa = math.max(0, scrollPausa - 30); menuInputTimer = 0.1 end
            if down then scrollPausa = math.min(maxScroll, scrollPausa + 30); menuInputTimer = 0.1 end
        end
        return
    end
    if estado == "levelup" then inputMenu(dt) return end
    if estado == "gameover" then
        local restart = love.keyboard.isDown("r") or love.keyboard.isDown("return") or love.keyboard.isDown("space")
        for _, joy in ipairs(love.joystick.getJoysticks()) do
            if joy:isGamepadDown("a") or joy:isGamepadDown("start") then restart = true end
        end
        if restart then 
            estado = "menu"
            love.load()
        end 
        return 
    end

    -- HITSTOP
    if juice.freeze > 0 then
        juice.freeze = juice.freeze - dt
        return
    end

    juice.flashPlayer = math.max(0, juice.flashPlayer - 3 * dt)
    
    -- Screen shake
    if juice.shakeMagnitude > 0 then
        juice.shakeX = (math.random() - 0.5) * juice.shakeMagnitude
        juice.shakeY = (math.random() - 0.5) * juice.shakeMagnitude
        juice.shakeMagnitude = juice.shakeMagnitude * 0.9
        if juice.shakeMagnitude < 0.5 then
            juice.shakeMagnitude = 0
            juice.shakeX = 0
            juice.shakeY = 0
        end
    end
    
    -- Squash & Stretch recovery
    jugador.escalaX = lerp(jugador.escalaX, 1, 10 * dt)
    jugador.escalaY = lerp(jugador.escalaY, 1, 10 * dt)

    tiempoJuego = tiempoJuego + dt
    -- Dificultad escala según selección
    local multiplicadorDif = {0.7, 1.0, 1.3, 1.6} -- Fácil, Normal, Difícil, Muy Difícil
    local baseDif = multiplicadorDif[dificultadSeleccionada] or 1.0
    local nivelMult = listaNiveles[nivelSeleccionado].difMult
    if tiempoJuego <= 180 then
        dificultad = (baseDif * nivelMult) * (1 + (tiempoJuego / 180) * 1.5)
    else
        dificultad = (baseDif * nivelMult) * (2.5 + ((tiempoJuego - 180) / 600) * 0.5)
    end
    
    -- Regeneración
    if jugador.regeneracion > 0 then
        jugador.vida = math.min(jugador.vidaMax, jugador.vida + jugador.regeneracion * dt)
    end
    
    -- Power-ups temporales
    jugador.invencible = math.max(0, jugador.invencible - dt)
    jugador.dashInvencible = math.max(0, jugador.dashInvencible - dt)
    jugador.escudo = math.max(0, jugador.escudo - dt)
    
    -- Combo timer y animaciones
    if combo.kills > 0 then
        combo.timer = combo.timer - dt
        if combo.timer <= 0 then
            combo.kills = 0
            combo.multiplicador = 1.0
            combo.lastLevel = 0
        else
            combo.multiplicador = 1.0 + (combo.kills * 0.02) + (combo.bonusMultiplicador or 0)
        end
    end
    combo.animScale = lerp(combo.animScale, 1.0, 8 * dt)
    combo.textTimer = math.max(0, combo.textTimer - dt)
    
    -- Actualizar indicadores de daño
    for i=#danoIndicadores,1,-1 do
        danoIndicadores[i].vida = danoIndicadores[i].vida - dt
        if danoIndicadores[i].vida <= 0 then
            table.remove(danoIndicadores, i)
        end
    end
    
    -- Actualizar misiones
    if estado == "jugando" then
        for _, mision in ipairs(misionesDiarias) do
            if not mision.completada then
                if mision.tipo == "kills" then
                    mision.progreso = enemigosMatados
                elseif mision.tipo == "tiempo" then
                    mision.progreso = math.floor(tiempoJuego)
                elseif mision.tipo == "nivel" then
                    mision.progreso = jugador.nivel
                end
                if mision.progreso >= mision.objetivo and not mision.completada then
                    mision.completada = true
                    datosGuardados.misionesCompletadas[_] = true
                    datosGuardados.monedas = datosGuardados.monedas + mision.recompensa
                    guardarDatos()
                    table.insert(textos, {x=ancho/2, y=alto/2-100, txt="¡MISIÓN COMPLETADA! +"..mision.recompensa.." monedas", vida=3, vy=-30})
                    if sonidos.levelup then sonidos.levelup:play() end
                end
            end
        end
    end

    movimientoJugador(dt)
    camara.x = lerp(camara.x, jugador.x - ancho/2, 5 * dt)
    camara.y = lerp(camara.y, jugador.y - alto/2, 5 * dt)

    weapons.gestionar(dt)
    entities.actualizarBalas(dt)
    entities.actualizarBalasEnemigas(dt)
    entities.actualizarMisiles(dt)
    entities.actualizarRayos(dt)
    entities.actualizarLlamas(dt)
    entities.actualizarBombas(dt)
    entities.actualizarShurikens(dt)
    entities.actualizarCadenas(dt)
    enemies.actualizar(dt)
    entities.actualizarGemas(dt)
    entities.actualizarPowerups(dt)
    actualizarParticulas(dt)
    actualizarOleadas(dt)
    actualizarEventos(dt)
    actualizarCofres(dt)
    
    for i=#textos,1,-1 do
        textos[i].y = textos[i].y + (textos[i].vy or -40) * dt
        textos[i].vida = textos[i].vida - dt
        if textos[i].vida <= 0 then table.remove(textos, i) end
    end
end

function spawnPowerup(x, y)
    local tipos = {"escudo", "velocidad", "dano", "invencible", "botiquin"}
    local tipo = tipos[math.random(#tipos)]
    table.insert(powerups, {x=x, y=y, tipo=tipo, vida=30})
end

function actualizarPowerups(dt)
    for i=#powerups,1,-1 do
        local p = powerups[i]
        p.vida = p.vida - dt
        
        if distancia(jugador.x, jugador.y, p.x, p.y) < 25 then
            if p.tipo == "escudo" then
                jugador.escudo = 8
                table.insert(textos, {x=p.x, y=p.y-20, txt="ESCUDO!", vida=1, vy=-50})
            elseif p.tipo == "velocidad" then
                jugador.velocidad = jugador.velocidadBase * 2
                table.insert(textos, {x=p.x, y=p.y-20, txt="VELOCIDAD x2!", vida=1, vy=-50})
                -- Resetear después de 8s
                jugador.velocidadTimer = 8
            elseif p.tipo == "dano" then
                jugador.multiplicadorDano = jugador.multiplicadorDanoBase * 2
                table.insert(textos, {x=p.x, y=p.y-20, txt="DAÑO x2!", vida=1, vy=-50})
                jugador.danoTimer = 8
            elseif p.tipo == "botiquin" then
                -- EFECTO DEL BOTIQUÍN: CURAR TODA LA VIDA
                jugador.vida = jugador.vidaMax
                table.insert(textos, {x=p.x, y=p.y-20, txt="¡SALUD MÁXIMA!", vida=1, vy=-50, color={0,1,0}})
                if sonidos.coin then sonidos.coin:play() end -- O un sonido de cura si tienes
            elseif p.tipo == "invencible" then
                jugador.invencible = 5
                table.insert(textos, {x=p.x, y=p.y-20, txt="INVENCIBLE!", vida=1, vy=-50})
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

function love.touchpressed(id, x, y)
    -- ==========================================
    -- 1. ESTADO: MENÚ PRINCIPAL
    -- ==========================================
    if estado == "menu" then
        -- Variables de diseño idénticas a dibujarMenu para calcular posiciones
        local numIconos = 6
        local espacioDisponible = alto - 40
        local spacing = math.min(80, espacioDisponible / numIconos)
        local startY = (alto - (spacing * numIconos)) / 2 + (spacing / 2)
        
        -- A. CLIC EN BARRA LATERAL (Izquierda)
        if x < ui.barWidth then
            for i=1, 6 do
                local centerY = startY + (i-1) * spacing
                -- Zona de toque permisiva (± mitad del espaciado)
                if y >= centerY - spacing/2 and y <= centerY + spacing/2 then
                    menuTab = i
                    -- Resetear scrolls al cambiar de pestaña
                    scrollMejoras, scrollLogros, scrollRecords, scrollTienda, scrollAjustes = 0,0,0,0,0
                    return
                end
            end
        
        -- B. CLIC EN ÁREA DE CONTENIDO (Derecha)
        else
            local cx = ui.barWidth + 20
            local cw = ancho - ui.barWidth - 40
            local topY = 60 

            -- TAB 1: JUGAR
            -- TAB 1: JUGAR Y SELECTOR (CORREGIDO COORDENADAS)
            if menuTab == 1 then
                -- Recalcular las mismas posiciones que en el Draw
                local cx = ui.barWidth + 20
                local diffW = 160
                local diffX = ancho - diffW - 20 
                local espacioDisponible = diffX - cx 
                local blockW = math.min(340, espacioDisponible - 10) 
                local blockX = cx + (espacioDisponible - blockW) / 2
                
                -- Variables Y
                local selY = alto - 180
                local selH = 60
                local btnY = alto - 80
                local btnH = 60

                -- A. DETECTAR CLIC EN SELECTOR DE NIVEL (Flechas y barra)
                -- Hemos ampliado la zona de clic X un poco (blockX - 40) para pillar las flechas
                if y >= selY and y <= selY + selH and x >= blockX - 40 and x <= blockX + blockW + 40 then
                    -- Mitad izquierda -> Bajar nivel
                    if x < blockX + (blockW / 2) then
                        if nivelSeleccionado > 1 then nivelSeleccionado = nivelSeleccionado - 1 end
                    else
                        -- Mitad derecha -> Subir nivel
                        if nivelSeleccionado < #listaNiveles then nivelSeleccionado = nivelSeleccionado + 1 end
                    end
                    return
                end

                -- B. BOTÓN JUGAR
                if x >= blockX and x <= blockX + blockW and y >= btnY and y <= btnY + btnH then
                    if nivelSeleccionado <= datosGuardados.nivelMaximoDesbloqueado then
                        iniciarJugadorConClase()
                        estado = "jugando"
                        datosGuardados.stats.partidasJugadas = datosGuardados.stats.partidasJugadas + 1
                    end
                    return
                end
                
                -- C. BOTONES DIFICULTAD
                local diffStartY = 80
                if x >= diffX and x <= diffX + diffW then
                    for i=1, 4 do
                        local bY = diffStartY + (i-1)*50
                        if y >= bY and y <= bY + 40 then
                            dificultadSeleccionada = i
                            return
                        end
                    end
                end

            -- TAB 2: MEJORAS (Con Scroll)
            elseif menuTab == 2 then
                -- Inicializar scroll si se toca fuera de botones
                if not touch.scroll.activo then
                    touch.scroll.activo = true; touch.scroll.touchId = id; touch.scroll.startY = y; touch.scroll.offsetY = scrollMejoras
                end
                
                -- Lógica de botones dentro de la lista
                local clickY = y + scrollMejoras
                local itemH = 90
                
                -- Detectar índice basado en altura
                local index = math.floor((clickY - topY) / itemH) + 1
                
                if index >= 1 and index <= 6 then -- Hay 6 mejoras
                    local rowTop = topY + (index-1) * itemH
                    -- Verificar que el toque esté dentro de la altura de la tarjeta (80px de alto)
                    if clickY >= rowTop and clickY <= rowTop + 80 then
                        local btnW = 90
                        local btnX = cx + cw - btnW - 10
                        
                        -- Botón Comprar (Derecha)
                        if x >= btnX and x <= btnX + btnW then
                            comprarMejora(index)
                        end
                        -- Botón Revertir (Izquierda del comprar)
                        if x >= btnX - 50 and x <= btnX - 10 then
                            revertirMejora(index)
                        end
                    end
                end

            -- TAB 5: TIENDA (Con Scroll)
            elseif menuTab == 5 then
                if not touch.scroll.activo then
                    touch.scroll.activo = true; touch.scroll.touchId = id; touch.scroll.startY = y; touch.scroll.offsetY = scrollTienda
                end
                
                local clickY = y + scrollTienda
                local currentY = topY + 30
                
                -- Detectar Armas
                local btnX = cx + cw - 100
                for _, arma in ipairs(armasCompra) do
                    -- Altura del item: 60px fondo + 10px margen = 70px
                    if clickY >= currentY and clickY <= currentY + 60 then
                        if x >= btnX and x <= btnX + 90 then comprarArma(arma.id) end
                    end
                    currentY = currentY + 70
                end
                
                currentY = currentY + 50 -- Salto de título "CLASES"
                -- Detectar Skins
                for _, skin in ipairs(skins) do
                    -- Altura del item: 70px fondo + 10px margen = 80px
                    if clickY >= currentY and clickY <= currentY + 70 then
                         if x >= btnX and x <= btnX + 90 then 
                             local unlocked = false
                             for _, id in ipairs(datosGuardados.skinsDesbloqueadas) do if id == skin.id then unlocked = true break end end
                             if unlocked then equiparSkin(skin.id) else comprarSkin(skin.id) end
                         end
                    end
                    currentY = currentY + 80
                end

            -- TAB 6: AJUSTES
            elseif menuTab == 6 then
                -- Iniciar scroll por si acaso
                if not touch.scroll.activo then touch.scroll.activo = true; touch.scroll.touchId = id; touch.scroll.startY = y; touch.scroll.offsetY = scrollAjustes end
                
                local btnY = topY + 20 + 45
                local clickY = y + scrollAjustes -- Ajustar scroll si lo hubiera
                
                if clickY >= btnY and clickY <= btnY + 40 then
                    if x >= cx + 20 and x <= cx + 70 then -- Menos
                         zoomJuego = math.max(0.5, zoomJuego - 0.1); datosGuardados.zoomJuego = zoomJuego; guardarDatos()
                    elseif x >= cx + 90 and x <= cx + 140 then -- Mas
                         zoomJuego = math.min(2.0, zoomJuego + 0.1); datosGuardados.zoomJuego = zoomJuego; guardarDatos()
                    end
                end
            
            -- TABS SCROLLABLES (Logros, Records)
            elseif menuTab == 3 then
                if not touch.scroll.activo then touch.scroll.activo = true; touch.scroll.touchId = id; touch.scroll.startY = y; touch.scroll.offsetY = scrollLogros end
            elseif menuTab == 4 then
                if not touch.scroll.activo then touch.scroll.activo = true; touch.scroll.touchId = id; touch.scroll.startY = y; touch.scroll.offsetY = scrollRecords end
            end
        end
        return
    end

    -- ==========================================
    -- 2. ESTADO: LEVEL UP (Durante juego)
    -- ==========================================
    -- ==========================================
    -- 2. ESTADO: LEVEL UP (Adaptado a móvil)
    -- ==========================================
    if estado == "levelup" then
        -- MISMAS MATEMÁTICAS QUE EN DRAW
        local espacioDisponible = alto - 140 
        local gap = 10
        local cardH = (espacioDisponible - (gap * 2)) / 3
        cardH = math.min(110, math.max(60, cardH)) 
        
        local totalH = (cardH * 3) + (gap * 2)
        local startY = (alto - 70 - totalH) / 2 + 35
        local cardW = ancho - 60
        local xStart = 30

        -- 1. Chequear clic en las 3 opciones
        for i, op in ipairs(opciones) do
            local rectY = startY + (i-1) * (cardH + gap)
            -- Detectar toque
            if x >= xStart and x <= xStart + cardW and y >= rectY and y <= rectY + cardH then
                op.aplicar()
                estado = "jugando"
                return
            end
        end

        -- 2. Chequear clic en botón Reroll (Anclado abajo)
        local btnRerollH = 50
        local btnRerollY = alto - btnRerollH - 15
        
        if rerollDisponible then
            if x >= ancho/2 - 80 and x <= ancho/2 + 80 and y >= btnRerollY and y <= btnRerollY + btnRerollH then
                rerollDisponible = false
                generarOpcionesLevelUp()
                rerollDisponible = false
                return
            end
        end
        return -- Salir para no tocar nada del juego de fondo
    end

    -- ==========================================
    -- 3. ESTADO: PAUSA
    -- ==========================================
    if estado == "pausa" then
        -- COORDENADAS EXACTAS DE love.draw (Para que coincida visual y táctil)
        local cx = 20
        local cw = ancho - 40        -- Ancho completo menos márgenes
        local bottomMargin = 140
        local btnH = 50              -- Altura usada en el draw (era 60 en el touch antiguo)
        
        -- Cálculos de posición Y idénticos al draw
        local btnResumeY = alto - bottomMargin + 20 
        local btnQuitY = btnResumeY + btnH + 15
        
        -- 1. Clic en CONTINUAR
        if x >= cx and x <= cx + cw and y >= btnResumeY and y <= btnResumeY + btnH then
            estado = "jugando"
            return
        end
        
        -- 2. Clic en SALIR
        if x >= cx and x <= cx + cw and y >= btnQuitY and y <= btnQuitY + btnH then
            estado = "gameover"
            datosGuardados.stats.mejorTiempo = math.max(datosGuardados.stats.mejorTiempo, tiempoJuego)
            datosGuardados.stats.mejorNivel = math.max(datosGuardados.stats.mejorNivel, jugador.nivel)
            monedasPartida = calcularMonedas()
            datosGuardados.monedas = datosGuardados.monedas + monedasPartida
            verificarLogros()
            agregarALeaderboard()
            guardarDatos()
            return
        end
        
        -- 3. Scroll Táctil (Solo si se toca por encima del botón Continuar)
        if y < btnResumeY then
            if not touch.scroll.activo then
                touch.scroll.activo = true
                touch.scroll.touchId = id
                touch.scroll.startY = y
                touch.scroll.offsetY = scrollPausa
            end
        end
        return
    end

    -- ==========================================
    -- 4. ESTADO: GAME OVER
    -- ==========================================
    if estado == "gameover" then
        -- Reiniciar al tocar cualquier parte
        estado = "menu"
        love.load() -- Recargar juego
        return
    end

    -- ==========================================
    -- 5. ESTADO: JUGANDO (Controles)
    -- ==========================================
    if estado == "jugando" then
       local j = touch.joystick
       -- Activar Joystick
       if distancia(x, y, j.x, j.y) < j.radio * 1.5 and not j.activo then 
           j.activo = true
           j.touchId = id
           -- Opcional: Reposicionar joystick al toque para mayor comodidad
           -- j.x, j.y = x, y 
           return 
       end
       
       -- Activar Dash
       local d = touch.btnDash
       if distancia(x, y, d.x, d.y) < d.radio * 1.5 and not d.activo then 
           d.activo = true
           d.touchId = id
           return 
       end
       
       -- Activar Pausa
       if distancia(x, y, touch.btnPausa.x, touch.btnPausa.y) < touch.btnPausa.radio * 1.5 then 
           estado = "pausa" 
       end
    end
end

function love.touchmoved(id, x, y)
    -- ==========================================
    -- 1. SCROLL EN MENÚ PRINCIPAL
    -- ==========================================
    if estado == "menu" and touch.scroll.activo and touch.scroll.touchId == id then
        local deltaY = y - touch.scroll.startY
        
        -- Marcar movimiento
        if math.abs(deltaY) > 5 then touch.scroll.moved = true end
        
        -- TAB 2: MEJORAS
        if menuTab == 2 then 
            local maxScroll = math.max(0, 600 - (alto - 200))
            scrollMejoras = math.max(0, math.min(maxScroll, touch.scroll.offsetY - deltaY))
        
        -- TAB 3: LOGROS (AUMENTADO)
        elseif menuTab == 3 then 
            -- Calculamos altura: Número de logros * 80px por tarjeta + margen extra
            local contentHeight = (#logros * 80) + 100 
            local viewHeight = alto - 80 -- Altura visible aproximada
            local maxScroll = math.max(0, contentHeight - viewHeight)
            scrollLogros = math.max(0, math.min(maxScroll, touch.scroll.offsetY - deltaY))
        
        -- TAB 4: RECORDS
        elseif menuTab == 4 then 
            local maxScroll = math.max(0, (#datosGuardados.leaderboard * 60) + 100 - (alto - 150))
            scrollRecords = math.max(0, math.min(maxScroll, touch.scroll.offsetY - deltaY))
        
        -- TAB 5: TIENDA
        elseif menuTab == 5 then 
            -- Altura estimada: (Armas + Skins) * altura promedio
            local contentHeight = (#armasCompra * 70) + (#skins * 80) + 200
            local maxScroll = math.max(0, contentHeight - (alto - 150))
            scrollTienda = math.max(0, math.min(maxScroll, touch.scroll.offsetY - deltaY))
        
        -- TAB 6: AJUSTES
        elseif menuTab == 6 then 
            local maxScroll = math.max(0, 400 - (alto - 200))
            scrollAjustes = math.max(0, math.min(maxScroll, touch.scroll.offsetY - deltaY))
        end
        return
    end
    
    -- ==========================================
    -- 2. SCROLL EN PAUSA (AUMENTADO)
    -- ==========================================
    if estado == "pausa" and touch.scroll.activo and touch.scroll.touchId == id then
        local deltaY = y - touch.scroll.startY
        
        -- Cálculo de altura total estimado:
        -- Stats (150) + Armas (aprox 800 si tienes muchas) + Sinergias (14 * 70 = 980) + Márgenes
        -- Valor seguro: 3000 píxeles de contenido total.
        local totalContentHeight = 3000 
        local visibleArea = alto - 240 -- Restamos margen superior y botones inferiores
        
        local maxScroll = math.max(0, totalContentHeight - visibleArea)
        
        scrollPausa = math.max(0, math.min(maxScroll, touch.scroll.offsetY - deltaY))
        return
    end
    
    -- ==========================================
    -- 3. JOYSTICK (JUEGO)
    -- ==========================================
    local j = touch.joystick
    if j.activo and j.touchId == id then
        j.dx = x - j.x
        j.dy = y - j.y
        local dist = math.sqrt(j.dx^2 + j.dy^2)
        if dist > j.radio then
            j.dx = (j.dx / dist) * j.radio
            j.dy = (j.dy / dist) * j.radio
        end
    end
end

function love.touchreleased(id, x, y)
    -- Liberar scroll
    if touch.scroll.activo and touch.scroll.touchId == id then
        local fueScroll = touch.scroll.moved
        
        touch.scroll.activo = false
        touch.scroll.touchId = nil
        touch.scroll.startY = 0
        touch.scroll.offsetY = 0
        touch.scroll.moved = false
        
        -- Si fue scroll, no procesar clics
        if fueScroll then
            return
        end
    end
    
    local j = touch.joystick
    if j.activo and j.touchId == id then
        j.activo = false
        j.touchId = nil
        j.dx = 0
        j.dy = 0
    end
    
    local d = touch.btnDash
    if d.activo and d.touchId == id then
        d.activo = false
        d.touchId = nil
    end
end

-- Soporte de mouse como táctil (para testing en PC)
function love.mousepressed(x, y, button)
    if button == 1 then
        love.touchpressed("mouse", x, y)
    end
end

function love.mousemoved(x, y)
    love.touchmoved("mouse", x, y)
end

function love.mousereleased(x, y, button)
    if button == 1 then
        love.touchreleased("mouse", x, y)
    end
end

function movimientoJugador(dt)
    -- Dash con sistema de cargas
    if jugador.dashCooldown > 0 then
        jugador.dashCooldown = jugador.dashCooldown - dt
        if jugador.dashCooldown <= 0 and jugador.dashCargas < jugador.dashCargasMax then
            jugador.dashCargas = jugador.dashCargas + 1
            jugador.dashCooldown = jugador.dashCargas < jugador.dashCargasMax and jugador.dashCooldownMax or 0
        end
    end
    
    if jugador.dashDuracion > 0 then
        jugador.dashDuracion = jugador.dashDuracion - dt
        jugador.x = jugador.x + jugador.dashDireccionX * 800 * dt
        jugador.y = jugador.y + jugador.dashDireccionY * 800 * dt
        jugador.dashInvencible = jugador.dashDuracion
        
        -- Dash con daño
        if jugador.dashDano > 0 then
            for _, e in ipairs(enemigos) do
                if distancia(jugador.x, jugador.y, e.x, e.y) < 50 then
                    hacerDano(e, jugador.dashDano)
                    crearExplosion(e.x, e.y, {0,1,1}, 10)
                end
            end
        end
        
        for i=1, 3 do
            table.insert(particulas, {
                x=jugador.x + math.random(-10,10), y=jugador.y + math.random(-10,10),
                vx=math.random(-50,50), vy=math.random(-50,50),
                vida=0.3, col={0,1,1}, size=4
            })
        end
        return
    end
    
    local ix, iy = 0, 0
    
    -- Controles táctiles
    if touch.joystick.activo then
        ix = touch.joystick.dx / touch.joystick.radio
        iy = touch.joystick.dy / touch.joystick.radio
    end
    
    -- Teclado
    if love.keyboard.isDown("left") or love.keyboard.isDown("a") then ix = -1 end
    if love.keyboard.isDown("right") or love.keyboard.isDown("d") then ix = 1 end
    if love.keyboard.isDown("up") or love.keyboard.isDown("w") then iy = -1 end
    if love.keyboard.isDown("down") or love.keyboard.isDown("s") then iy = 1 end
    
    local joys = love.joystick.getJoysticks()
    for _, joy in ipairs(joys) do
        local axisX = joy:getGamepadAxis("leftx")
        local axisY = joy:getGamepadAxis("lefty")
        if math.abs(axisX) > 0.3 then ix = axisX > 0 and 1 or -1 end
        if math.abs(axisY) > 0.3 then iy = axisY > 0 and 1 or -1 end
        if joy:isGamepadDown("dpleft") then ix = -1 end
        if joy:isGamepadDown("dpright") then ix = 1 end
        if joy:isGamepadDown("dpup") then iy = -1 end
        if joy:isGamepadDown("dpdown") then iy = 1 end
    end
    
    -- Dash con Shift o botón B del mando o táctil
    local dashPressed = love.keyboard.isDown("lshift") or love.keyboard.isDown("rshift") or touch.btnDash.activo
    for _, joy in ipairs(joys) do
        if joy:isGamepadDown("rightshoulder") then dashPressed = true end
    end
    
    if dashPressed and jugador.dashCargas > 0 and (ix ~= 0 or iy ~= 0) then
        local len = math.sqrt(ix^2 + iy^2)
        jugador.dashDireccionX = ix/len
        jugador.dashDireccionY = iy/len
        jugador.dashDuracion = 0.2
        jugador.dashCargas = jugador.dashCargas - 1
        if jugador.dashCargas == 0 then
            jugador.dashCooldown = jugador.dashCooldownMax
        end
        crearExplosion(jugador.x, jugador.y, {0,1,1}, 15)
    end
    
    if ix ~= 0 or iy ~= 0 then
        local len = math.sqrt(ix^2 + iy^2)
        ix, iy = ix/len, iy/len
        jugador.vx = lerp(jugador.vx, ix * jugador.velocidad, 8 * dt)
        jugador.vy = lerp(jugador.vy, iy * jugador.velocidad, 8 * dt)
        jugador.angulo = math.atan2(iy, ix)
    else
        jugador.vx = lerp(jugador.vx, 0, 8 * dt)
        jugador.vy = lerp(jugador.vy, 0, 8 * dt)
    end
    
    -- Trail y efectos de movimiento
    local velocidadActual = math.sqrt(jugador.vx^2 + jugador.vy^2)
    
    -- Afterimages con velocidad alta
    if jugador.velocidadTimer and velocidadActual > 250 then
        table.insert(jugador.trail, {x=jugador.x, y=jugador.y, angulo=jugador.angulo, vida=0.3})
    elseif jugador.dashDuracion > 0 then
        table.insert(jugador.trail, {x=jugador.x, y=jugador.y, angulo=jugador.angulo, vida=0.2})
    elseif velocidadActual > 150 then
        if math.random() < 0.3 then
            table.insert(jugador.trail, {x=jugador.x, y=jugador.y, angulo=jugador.angulo, vida=0.15})
        end
    end
    
    -- Efectos de polvo al cambiar dirección
    local cambioX = jugador.vx - (jugador.lastVx or 0)
    local cambioY = jugador.vy - (jugador.lastVy or 0)
    local cambioDireccion = math.sqrt(cambioX^2 + cambioY^2)
    
    if cambioDireccion > 100 and velocidadActual > 100 then
        for i=1, 5 do
            table.insert(particulas, {
                x=jugador.x + math.random(-10,10),
                y=jugador.y + math.random(-10,10),
                vx=math.random(-80,80),
                vy=math.random(-80,80),
                vida=0.4,
                col={0.7, 0.7, 0.7},
                size=3
            })
        end
    end
    
    jugador.lastVx = jugador.vx
    jugador.lastVy = jugador.vy
    jugador.x = jugador.x + jugador.vx * dt
    jugador.y = jugador.y + jugador.vy * dt
    
    -- Actualizar trail
    for i=#jugador.trail,1,-1 do
        jugador.trail[i].vida = jugador.trail[i].vida - dt
        if jugador.trail[i].vida <= 0 then
            table.remove(jugador.trail, i)
        end
    end
end



function spawnEnemigo(tipoForzado)
    enemies.spawn(tipoForzado)
end

function spawnPowerup(x, y)
    entities.spawnPowerup(x, y)
end

function generarOpcionesLevelUp()
    upgrades.generarOpciones()
end



function actualizarParticulas(dt)
    for i=#particulas,1,-1 do
        local p = particulas[i]
        if p.esOnda then
            p.radio = p.radio + 300 * dt
            p.vida = p.vida - dt
        else
            p.x = p.x + p.vx * dt
            p.y = p.y + p.vy * dt
            p.vx = p.vx * 0.9
            p.vy = p.vy * 0.9
            p.vida = p.vida - dt
        end
        if p.vida <= 0 then table.remove(particulas, i) end
    end
    while #particulas > 500 do table.remove(particulas, 1) end
end

function actualizarOleadas(dt)
    if oleada.activa then
        if oleada.enemigosRestantes <= 0 then
            oleada.activa = false
            oleada.timer = oleada.intervalo
            table.insert(cofres, {x=jugador.x + math.random(-100,100), y=jugador.y + math.random(-100,100), abierto=false})
            table.insert(textos, {x=ancho/2, y=alto/2-50, txt="¡OLEADA COMPLETADA!", vida=3, vy=-30})
        end
    else
        oleada.timer = oleada.timer - dt
        if oleada.timer <= 10 and oleada.timer > 9.9 then
            oleada.aviso = 5
            table.insert(textos, {x=ancho/2, y=alto/2, txt="¡OLEADA EN 10 SEGUNDOS!", vida=3, vy=-20})
        end
        if oleada.timer <= 0 then
            iniciarOleada()
        end
    end
    oleada.aviso = math.max(0, oleada.aviso - dt)
end

function iniciarOleada()
    oleada.activa = true
    oleada.enemigosRestantes = 20 + math.floor(tiempoJuego / 60) * 5
    table.insert(textos, {x=ancho/2, y=alto/2, txt="¡OLEADA INICIADA!", vida=2, vy=-40})
    for i=1, oleada.enemigosRestantes do
        spawnEnemigo()
    end
end

function iniciarEvento()
    local tipos = {"meteoros", "gigantes", "cofres", "eclipse", "goldrush"}
    eventos.tipo = tipos[math.random(#tipos)]
    eventos.activo = true
    eventos.duracion = 20
    eventos.timer = eventos.duracion
    
    if eventos.tipo == "meteoros" then
        table.insert(textos, {x=ancho/2, y=alto/2-80, txt="¡LLUVIA DE METEOROS!", vida=3, vy=-30})
        eventos.meteoros = {}
    elseif eventos.tipo == "gigantes" then
        table.insert(textos, {x=ancho/2, y=alto/2-80, txt="¡INVASIÓN GIGANTE!", vida=3, vy=-30})
        for i=1, 5 do
            local e = enemies.crear(math.random(1,5), jugador.x + math.random(-400,400), jugador.y + math.random(-400,400))
            e.vida = e.vida * 3
            e.radio = e.radio * 1.8
            e.xp = e.xp * 3
            e.gigante = true
            table.insert(enemigos, e)
        end
    elseif eventos.tipo == "cofres" then
        table.insert(textos, {x=ancho/2, y=alto/2-80, txt="¡TESORO ABUNDANTE!", vida=3, vy=-30})
        for i=1, 5 do
            table.insert(cofres, {x=jugador.x + math.random(-300,300), y=jugador.y + math.random(-300,300), abierto=false})
        end
    elseif eventos.tipo == "eclipse" then
        table.insert(textos, {x=ancho/2, y=alto/2-80, txt="¡ECLIPSE TOTAL!", vida=3, vy=-30})
    elseif eventos.tipo == "goldrush" then
        table.insert(textos, {x=ancho/2, y=alto/2-80, txt="¡FIEBRE DEL ORO!", vida=3, vy=-30})
        -- Duplicar XP de gemas durante el evento
        eventos.goldMultiplier = 2.0
    end
    
    eventos.nextEvento = tiempoJuego + 60 + math.random(30)
end

function actualizarEventos(dt)
    if not eventos.activo and tiempoJuego >= eventos.nextEvento then
        iniciarEvento()
    end
    
    if eventos.activo then
        eventos.timer = eventos.timer - dt
        
        if eventos.tipo == "meteoros" then
            -- Reducida frecuencia de 0.15 a 0.08
            if math.random() < 0.08 then
                local mx = jugador.x + math.random(-400, 400)
                local my = jugador.y + math.random(-400, 400)
                table.insert(eventos.meteoros, {x=mx, y=my, aviso=1.5, exploto=false})
            end
            
            for i=#eventos.meteoros, 1, -1 do
                local m = eventos.meteoros[i]
                m.aviso = m.aviso - dt * 1.5
                if m.aviso <= 0 and not m.exploto then
                    m.exploto = true
                    crearExplosionMejorada(m.x, m.y, {1,0.5,0}, 80)
                    addScreenShake(10)
                    for _, e in ipairs(enemigos) do
                        if distancia(m.x, m.y, e.x, e.y) < 100 then
                            hacerDano(e, 50)
                        end
                    end
                    -- Reducido daño al jugador de 30 a 20 y verificar game over
                    if distancia(m.x, m.y, jugador.x, jugador.y) < 100 and jugador.invencible <= 0 and jugador.dashInvencible <= 0 and jugador.escudo <= 0 then
                        jugador.vida = jugador.vida - 20 * (1 - jugador.armadura)
                        juice.flashPlayer = 0.5
                        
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
                    if sonidos.explosion then sonidos.explosion:clone():play() end
                end
                if m.exploto and m.aviso < -0.5 then
                    table.remove(eventos.meteoros, i)
                end
            end
        end
        
        if eventos.timer <= 0 then
            eventos.activo = false
            eventos.meteoros = {}
            eventos.goldMultiplier = nil
        end
    end
end

function agregarALeaderboard()
    local entrada = {
        tiempo = math.floor(tiempoJuego),
        nivel = jugador.nivel,
        enemigos = enemigosMatados,
        dano = math.floor(danoTotal),
        fecha = os.date("%d/%m/%y %H:%M")
    }
    
    table.insert(datosGuardados.leaderboard, entrada)
    
    table.sort(datosGuardados.leaderboard, function(a, b)
        return a.tiempo > b.tiempo
    end)
    
    while #datosGuardados.leaderboard > 20 do
        table.remove(datosGuardados.leaderboard)
    end
end

function actualizarCofres(dt)
    for i=#cofres,1,-1 do
        local c = cofres[i]
        if not c.abierto and distancia(jugador.x, jugador.y, c.x, c.y) < 30 then
            c.abierto = true
            
            -- Monedas
            local monedas = 100 + math.floor(tiempoJuego / 60) * 25
            datosGuardados.monedas = datosGuardados.monedas + monedas
            monedasPartida = monedasPartida + monedas
            table.insert(textos, {x=c.x, y=c.y-40, txt="+" .. monedas .. " MONEDAS!", vida=2, vy=-50})
            
            -- XP masivo
            local xpGanado = jugador.xpSiguiente * 0.5
            jugador.xp = jugador.xp + xpGanado
            table.insert(textos, {x=c.x, y=c.y-20, txt="+" .. math.floor(xpGanado) .. " XP!", vida=2, vy=-60})
            
            -- Power-up garantizado
            spawnPowerup(c.x, c.y)
            
            -- Curación
            jugador.vida = math.min(jugador.vidaMax, jugador.vida + 30)
            table.insert(textos, {x=c.x, y=c.y, txt="+30 HP!", vida=2, vy=-70})
            
            crearExplosion(c.x, c.y, {1,1,0}, 30)
            if sonidos.coin then sonidos.coin:play() end
            if sonidos.levelup then sonidos.levelup:play() end
            
            -- Verificar level up
            if jugador.xp >= jugador.xpSiguiente then
                jugador.xp = jugador.xp - jugador.xpSiguiente
                jugador.xpSiguiente = math.floor(jugador.xpSiguiente * (1.4 - datosGuardados.mejoras.xp * 0.02))
                jugador.nivel = jugador.nivel + 1
                generarOpcionesLevelUp()
                estado = "levelup"
                addFreeze(0.2)
            end
        end
        if c.abierto then table.remove(cofres, i) end
    end
end

function generarOpcionesLevelUp()
    opciones = {}
    local posibles = {}
    
    -- Primero verificar sinergias
    for _, sin in ipairs(sinergias) do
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
    for _, item in ipairs(catalogo) do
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

function inputMenu(dt)
    if not menuTimer then menuTimer = 0 end
    menuTimer = menuTimer - dt
    if menuTimer > 0 then return end
    
    local up, down, ok, reroll = false, false, false, false
    -- Teclado
    if love.keyboard.isDown("up") or love.keyboard.isDown("w") then up = true end
    if love.keyboard.isDown("down") or love.keyboard.isDown("s") then down = true end
    if love.keyboard.isDown("return") or love.keyboard.isDown("space") then ok = true end
    if love.keyboard.isDown("r") then reroll = true end
    
    -- Gamepad
    for _, joy in ipairs(love.joystick.getJoysticks()) do
        if joy:isGamepadDown("dpup") or joy:getGamepadAxis("lefty") < -0.5 then up = true end
        if joy:isGamepadDown("dpdown") or joy:getGamepadAxis("lefty") > 0.5 then down = true end
        if joy:isGamepadDown("a") then ok = true end
        if joy:isGamepadDown("x") then reroll = true end
    end
    
    if up then seleccion = seleccion - 1; if seleccion < 1 then seleccion = #opciones end; menuTimer = 0.2 end
    if down then seleccion = seleccion + 1; if seleccion > #opciones then seleccion = 1 end; menuTimer = 0.2 end
    if ok then
        opciones[seleccion].aplicar()
        estado = "jugando"
        menuTimer = 0.3
    end
    if reroll and rerollDisponible then
        rerollDisponible = false
        generarOpcionesLevelUp()
        rerollDisponible = false
        menuTimer = 0.3
    end
end

-- GAME JUICE HELPERS
function addFreeze(amt) juice.freeze = amt end
function recoil(amt) 
    jugador.x = jugador.x - math.cos(jugador.angulo) * amt * 0.1
    jugador.y = jugador.y - math.sin(jugador.angulo) * amt * 0.1
    jugador.escalaX = 1.3
    jugador.escalaY = 0.7
end
function hacerDano(e, dmg)
    local danoFinal = dmg * jugador.multiplicadorDano
    
    -- Críticos
    local esCritico = false
    if jugador.critico > 0 and math.random() < jugador.critico then
        danoFinal = danoFinal * 2
        esCritico = true
    end
    
    e.vida = e.vida - danoFinal
    e.flash = 0.1
    e.escalaX = 1.4
    e.escalaY = 0.6
    danoTotal = danoTotal + danoFinal
    
    if esCritico then
        table.insert(textos, {x=e.x + math.random(-10,10), y=e.y-20, txt=math.floor(danoFinal).."!", vida=0.8, vy=-80, critico=true})
    else
        table.insert(textos, {x=e.x + math.random(-10,10), y=e.y-20, txt=math.floor(danoFinal), vida=0.6, vy=-60})
    end
end
function crearExplosion(x, y, col, cant)
    for i=1, (cant or 8) do
        table.insert(particulas, {
            x=x, y=y, vx=math.random(-150,150), vy=math.random(-150,150),
            vida=math.random(0.3, 0.6), col=col, size=math.random(3,6)
        })
    end
    if cant and cant > 30 then
        addScreenShake(cant / 5)
    end
end
function crearOnda(radio, col)
    for i=0, 6.28, 0.3 do
        table.insert(particulas, {
            x=jugador.x + math.cos(i)*radio, y=jugador.y + math.sin(i)*radio,
            vx=math.cos(i)*100, vy=math.sin(i)*100, vida=0.2, col=col, size=2
        })
    end
end
function buscarEnemigoCercano()
    local best = nil
    local minD = 9999
    for _, e in ipairs(enemigos) do
        local d = distancia(jugador.x, jugador.y, e.x, e.y)
        if d < 500 and d < minD then
            minD = d
            best = e
        end
    end
    return best
end

function addScreenShake(magnitude)
    juice.shakeMagnitude = math.max(juice.shakeMagnitude, magnitude)
end

function crearExplosionMejorada(x, y, col, cant)
    for i=1, cant do
        local ang = math.random() * math.pi * 2
        local vel = math.random(100, 300)
        table.insert(particulas, {
            x=x, y=y,
            vx=math.cos(ang) * vel,
            vy=math.sin(ang) * vel,
            vida=math.random(0.4, 0.8),
            col=col,
            size=math.random(4, 10)
        })
    end
    for i=1, 3 do
        table.insert(particulas, {
            x=x, y=y, vx=0, vy=0,
            vida=0.3, col={1,1,1},
            size=cant, esOnda=true, radio=0
        })
    end
end

function iniciarJugadorConClase()
    -- 1. Valores base
    jugador.x = 0
    jugador.y = 0
    jugador.vx = 0
    jugador.vy = 0
    jugador.nivel = 1
    jugador.xp = 0
    jugador.xpSiguiente = 20
    jugador.angulo = 0
    jugador.escalaX = 1
    jugador.escalaY = 1
    jugador.regeneracion = 0
    jugador.armadura = 0
    jugador.invencible = 0
    jugador.dashInvencible = 0
    jugador.escudo = 0
    jugador.critico = 0
    jugador.dashCooldown = 0
    jugador.dashDuracion = 0
    jugador.dashCargas = 1
    jugador.dashCargasMax = 1
    jugador.dashDano = 0
    jugador.dashCooldownMax = 4.0
    jugador.trail = {}
    jugador.xpMultiplicador = 1.0
    
    -- 2. Cargar mejoras permanentes
    aplicarMejorasPermanentes()
    
    -- 3. Buscar skin actual y aplicar BONUS DE CLASE
    local skinData = nil
    for _, s in ipairs(skins) do
        if s.id == datosGuardados.skinActual then skinData = s break end
    end
    
    if skinData and skinData.bonus then
        if skinData.bonus.vida then
            jugador.vidaMax = jugador.vidaMax + skinData.bonus.vida
            jugador.vida = jugador.vidaMax
        end
        if skinData.bonus.dano then
            jugador.multiplicadorDano = jugador.multiplicadorDano + skinData.bonus.dano
            jugador.multiplicadorDanoBase = jugador.multiplicadorDanoBase + skinData.bonus.dano
        end
        if skinData.bonus.velocidad then
            jugador.velocidad = jugador.velocidad + skinData.bonus.velocidad
            jugador.velocidadBase = jugador.velocidadBase + skinData.bonus.velocidad
        end
        if skinData.bonus.regeneracion then
            jugador.regeneracion = jugador.regeneracion + skinData.bonus.regeneracion
        end
        if skinData.bonus.xp then
            jugador.xpMultiplicador = jugador.xpMultiplicador + skinData.bonus.xp
        end
        if skinData.bonus.imang then
            jugador.imang = jugador.imang + skinData.bonus.imang
        end
        if skinData.bonus.dashCooldown then
            jugador.dashCooldownMax = jugador.dashCooldownMax + skinData.bonus.dashCooldown
        end
        if skinData.bonus.cooldown then
            -- Aplicar reducción global de cooldown a todas las armas
            for _, arma in pairs(stats) do
                if type(arma) == "table" and arma.cooldown then
                    arma.cooldown = arma.cooldown * (1 + skinData.bonus.cooldown)
                end
            end
        end
    end
end

function love.draw()
    -- Pantalla de carga en negro
    if not cargaCompleta then
        love.graphics.clear(0, 0, 0)
        return
    end
    
    -- AHORA (Usar color del nivel):
    local coloresNivel = listaNiveles[nivelSeleccionado].colores
    love.graphics.clear(coloresNivel.bg)
    -- ===================

    if estado == "menu" then
        dibujarMenu()
        return
    end
    
    if estado == "menu" then
        dibujarMenu()
        return
    end
    
    love.graphics.push()
    love.graphics.translate(ancho/2, alto/2)
    love.graphics.scale(zoomJuego, zoomJuego)
    love.graphics.translate(-ancho/2, -alto/2)
    -- Aplicar movimiento de cámara y temblor (shake)
    local shakeX = juice.shakeX or 0
    local shakeY = juice.shakeY or 0
    love.graphics.translate(-camara.x + shakeX, -camara.y + shakeY)
    
    -- 2. AQUÍ BORRAS EL GRID ANTIGUO Y PONES ESTO:
    dibujarFondoProcedural()
    
    -- LÁSER con glow
    if stats.laser.nivel > 0 then
        if stats.laser.circular then
            local lx = jugador.x + math.cos(stats.laser.anguloCircular) * stats.laser.alcance
            local ly = jugador.y + math.sin(stats.laser.anguloCircular) * stats.laser.alcance
            -- Glow exterior
            love.graphics.setColor(1, 0, 0, 0.15)
            love.graphics.setLineWidth(stats.laser.ancho * 3)
            love.graphics.line(jugador.x, jugador.y, lx, ly)
            -- Glow medio
            love.graphics.setColor(1, 0.3, 0, 0.4)
            love.graphics.setLineWidth(stats.laser.ancho * 1.5)
            love.graphics.line(jugador.x, jugador.y, lx, ly)
            -- Core brillante
            love.graphics.setColor(1, 1, 1, 0.9)
            love.graphics.setLineWidth(stats.laser.ancho * 0.5)
            love.graphics.line(jugador.x, jugador.y, lx, ly)
            love.graphics.setLineWidth(1)
        else
            local target = buscarEnemigoCercano()
            if target and distancia(jugador.x, jugador.y, target.x, target.y) < stats.laser.alcance then
                -- Glow exterior
                love.graphics.setColor(1, 0, 0, 0.15)
                love.graphics.setLineWidth(stats.laser.ancho * 3)
                love.graphics.line(jugador.x, jugador.y, target.x, target.y)
                -- Glow medio
                love.graphics.setColor(1, 0.3, 0, 0.4)
                love.graphics.setLineWidth(stats.laser.ancho * 1.5)
                love.graphics.line(jugador.x, jugador.y, target.x, target.y)
                -- Core brillante
                love.graphics.setColor(1, 1, 1, 0.9)
                love.graphics.setLineWidth(stats.laser.ancho * 0.5)
                love.graphics.line(jugador.x, jugador.y, target.x, target.y)
                love.graphics.setLineWidth(1)
            end
        end
    end
    
    -- LLAMAS con efecto de fuego
    for _, l in ipairs(llamas) do
        local alpha = l.vida / 0.4
        if l.electrico then
            -- Llamas eléctricas (azul-amarillo)
            love.graphics.setColor(0.5, 0.5, 1, alpha * 0.4)
            love.graphics.circle("fill", l.x, l.y, l.size * 1.5)
            love.graphics.setColor(0.7, 0.7, 1, alpha)
            love.graphics.circle("fill", l.x, l.y, l.size)
            love.graphics.setColor(1, 1, 0, alpha * 0.8)
            love.graphics.circle("fill", l.x, l.y, l.size * 0.5)
        else
            -- Glow naranja
            love.graphics.setColor(1, 0.5, 0, alpha * 0.4)
            love.graphics.circle("fill", l.x, l.y, l.size * 1.5)
            -- Llama
            love.graphics.setColor(1, 0.7, 0, alpha)
            love.graphics.circle("fill", l.x, l.y, l.size)
            -- Core amarillo
            love.graphics.setColor(1, 1, 0, alpha * 0.8)
            love.graphics.circle("fill", l.x, l.y, l.size * 0.5)
        end
    end
    
    -- BOMBAS con temporizador
    for _, b in ipairs(bombas) do
        local pulse = 1 + math.sin(b.timer * 10) * 0.3
        -- Glow rojo pulsante
        love.graphics.setColor(1, 0, 0, 0.3 * pulse)
        love.graphics.circle("fill", b.x, b.y, 20 * pulse)
        -- Bomba
        love.graphics.setColor(0.8, 0, 0)
        love.graphics.circle("fill", b.x, b.y, 12)
        -- Indicador de radio
        love.graphics.setColor(1, 0, 0, 0.2)
        love.graphics.circle("line", b.x, b.y, b.radio)
        -- Temporizador
        love.graphics.setColor(1, 1, 1)
        love.graphics.print(string.format("%.1f", b.timer), b.x - 10, b.y - 20)
    end
    
    -- SHURIKENS giratorios
    for _, s in ipairs(shurikens) do
        love.graphics.push()
        love.graphics.translate(s.x, s.y)
        love.graphics.rotate(s.rotacion)
        -- Glow azul
        love.graphics.setColor(0.5, 0.5, 1, 0.4)
        love.graphics.circle("fill", 0, 0, 15)
        -- Shuriken
        love.graphics.setColor(0.7, 0.7, 1)
        for i=0, 3 do
            local ang = (math.pi / 2) * i
            love.graphics.polygon("fill",
                math.cos(ang) * 12, math.sin(ang) * 12,
                math.cos(ang + 0.3) * 5, math.sin(ang + 0.3) * 5,
                math.cos(ang + math.pi/2) * 5, math.sin(ang + math.pi/2) * 5
            )
        end
        -- Centro
        love.graphics.setColor(1, 1, 1)
        love.graphics.circle("fill", 0, 0, 3)
        love.graphics.pop()
    end
    
    -- CADENAS DE RELÁMPAGOS con glow más intenso
    for _, c in ipairs(cadenas) do
        for i=1, #c.puntos-1 do
            -- Glow exterior amarillo brillante
            love.graphics.setColor(1, 1, 0, c.vida * 0.4)
            love.graphics.setLineWidth(16)
            love.graphics.line(c.puntos[i].x, c.puntos[i].y, c.puntos[i+1].x, c.puntos[i+1].y)
            -- Glow medio
            love.graphics.setColor(1, 1, 0.5, c.vida * 0.7)
            love.graphics.setLineWidth(8)
            love.graphics.line(c.puntos[i].x, c.puntos[i].y, c.puntos[i+1].x, c.puntos[i+1].y)
            -- Core blanco brillante
            love.graphics.setColor(1, 1, 1, c.vida)
            love.graphics.setLineWidth(3)
            love.graphics.line(c.puntos[i].x, c.puntos[i].y, c.puntos[i+1].x, c.puntos[i+1].y)
        end
        love.graphics.setLineWidth(1)
    end
    
    -- RAYOS con glow eléctrico
    for _, r in ipairs(rayos) do
        for i=1, #r.puntos-1 do
            -- Glow exterior azul
            love.graphics.setColor(0.3, 0.3, 1, r.vida * 0.3)
            love.graphics.setLineWidth(12)
            love.graphics.line(r.puntos[i].x, r.puntos[i].y, r.puntos[i+1].x, r.puntos[i+1].y)
            -- Glow medio
            love.graphics.setColor(0.5, 0.5, 1, r.vida * 0.6)
            love.graphics.setLineWidth(6)
            love.graphics.line(r.puntos[i].x, r.puntos[i].y, r.puntos[i+1].x, r.puntos[i+1].y)
            -- Core blanco brillante
            love.graphics.setColor(1, 1, 1, r.vida)
            love.graphics.setLineWidth(2)
            love.graphics.line(r.puntos[i].x, r.puntos[i].y, r.puntos[i+1].x, r.puntos[i+1].y)
        end
        love.graphics.setLineWidth(1)
    end
    
    -- Balas con trail y glow
    for _, b in ipairs(balas) do
        -- Trail con fade
        for i=1, #b.trail-1 do
            local alpha = (i / #b.trail) * 0.6
            love.graphics.setColor(0, 1, 1, alpha)
            love.graphics.setLineWidth(3)
            love.graphics.line(b.trail[i].x, b.trail[i].y, b.trail[i+1].x, b.trail[i+1].y)
        end
        love.graphics.setLineWidth(1)
        
        love.graphics.push()
        love.graphics.translate(b.x, b.y)
        love.graphics.rotate(b.ang)
        -- Glow exterior
        love.graphics.setColor(0, 1, 1, 0.3)
        love.graphics.rectangle("fill", -10, -4, 20, 8)
        -- Core brillante
        love.graphics.setColor(0.5, 1, 1)
        love.graphics.rectangle("fill", -8, -2, 16, 4)
        -- Punto brillante
        love.graphics.setColor(1, 1, 1)
        love.graphics.rectangle("fill", 4, -1, 4, 2)
        love.graphics.pop()
    end
    
    -- MISILES con trail de fuego
    for _, m in ipairs(misiles) do
        -- Trail de humo
        for i=1, 5 do
            local offset = i * 8
            local alpha = (1 - i/5) * 0.4
            love.graphics.setColor(0.5, 0.3, 0, alpha)
            love.graphics.circle("fill", m.x - math.cos(math.atan2(m.vy, m.vx)) * offset, 
                                         m.y - math.sin(math.atan2(m.vy, m.vx)) * offset, 6 - i)
        end
        -- Glow naranja
        love.graphics.setColor(1, 0.5, 0, 0.4)
        love.graphics.circle("fill", m.x, m.y, 10)
        -- Misil
        love.graphics.setColor(1, 0.5, 0)
        love.graphics.circle("fill", m.x, m.y, 6)
        -- Core amarillo
        love.graphics.setColor(1, 1, 0, 0.8)
        love.graphics.circle("fill", m.x, m.y, 3)
    end
    
    -- Partículas con glow
    for _, p in ipairs(particulas) do
        if p.esOnda then
            -- Onda expansiva
            love.graphics.setColor(p.col[1], p.col[2], p.col[3], p.vida * 0.6)
            love.graphics.setLineWidth(4)
            love.graphics.circle("line", p.x, p.y, p.radio)
            love.graphics.setLineWidth(1)
        else
            -- Glow
            love.graphics.setColor(p.col[1], p.col[2], p.col[3], p.vida * 0.3)
            love.graphics.circle("fill", p.x + p.size/2, p.y + p.size/2, p.size * 1.5)
            -- Partícula
            love.graphics.setColor(p.col[1], p.col[2], p.col[3], p.vida)
            love.graphics.rectangle("fill", p.x, p.y, p.size, p.size)
        end
    end
    
    -- Meteoros (avisos)
    if eventos.activo and eventos.tipo == "meteoros" then
        for _, m in ipairs(eventos.meteoros) do
            if not m.exploto then
                local pulse = 1 + math.sin(tiempoJuego * 15) * 0.3
                love.graphics.setBlendMode("add")
                love.graphics.setColor(1, 0, 0, m.aviso * 0.4 * pulse)
                love.graphics.circle("fill", m.x, m.y, 100)
                love.graphics.setBlendMode("alpha")
                love.graphics.setColor(1, 0, 0, m.aviso * 0.8)
                love.graphics.setLineWidth(3)
                love.graphics.circle("line", m.x, m.y, 100)
                love.graphics.setLineWidth(1)
            end
        end
    end
    
    -- Aura con pulso y glow
    if stats.aura.nivel > 0 then
        local pulse = 1 + math.sin(tiempoJuego * 4) * 0.1
        -- Glow exterior
        love.graphics.setColor(1, 0.6, 0, 0.1)
        love.graphics.circle("fill", jugador.x, jugador.y, stats.aura.radio * pulse * 1.2)
        -- Aura principal
        love.graphics.setColor(1, 0.6, 0, 0.25)
        love.graphics.circle("fill", jugador.x, jugador.y, stats.aura.radio * pulse)
        -- Borde brillante
        love.graphics.setLineWidth(3)
        love.graphics.setColor(1, 0.8, 0, 0.6)
        love.graphics.circle("line", jugador.x, jugador.y, stats.aura.radio * pulse)
        love.graphics.setLineWidth(1)
    end
    
    love.graphics.setBlendMode("alpha")
    -- Gemas con glow y rotación
    for _, g in ipairs(gemas) do
        local pulse = 1 + math.sin(tiempoJuego * 6 + g.x) * 0.2
        -- Glow
        love.graphics.setBlendMode("add")
        love.graphics.setColor(0, 1, 0.5, 0.4)
        love.graphics.circle("fill", g.x, g.y, 8 * pulse)
        love.graphics.setBlendMode("alpha")
        -- Gema
        love.graphics.setColor(0, 1, 0.5)
        love.graphics.circle("fill", g.x, g.y, 5, 4)
        -- Brillo
        love.graphics.setColor(1, 1, 1, 0.8)
        love.graphics.circle("fill", g.x - 1, g.y - 1, 2)
    end
    
    -- Cofres
    for _, c in ipairs(cofres) do
        if not c.abierto then
            local pulse = 1 + math.sin(tiempoJuego * 4) * 0.15
            love.graphics.push()
            love.graphics.translate(c.x, c.y)
            love.graphics.scale(pulse, pulse)
            
            love.graphics.setBlendMode("add")
            love.graphics.setColor(1, 1, 0, 0.4)
            love.graphics.rectangle("fill", -20, -20, 40, 40, 5, 5)
            love.graphics.setBlendMode("alpha")
            
            love.graphics.setColor(0.8, 0.6, 0.2)
            love.graphics.rectangle("fill", -18, -18, 36, 36, 4, 4)
            love.graphics.setColor(1, 1, 0)
            love.graphics.rectangle("line", -18, -18, 36, 36, 4, 4)
            love.graphics.rectangle("fill", -15, -5, 30, 10, 2, 2)
            love.graphics.setColor(1, 1, 1)
            love.graphics.circle("fill", 0, 0, 4)
            love.graphics.pop()
        end
    end
    
    -- Power-ups con glow y efectos
    for _, p in ipairs(powerups) do
        local pulse = 1 + math.sin(tiempoJuego * 8) * 0.2
        love.graphics.push()
        love.graphics.translate(p.x, p.y)
        love.graphics.scale(pulse, pulse)
        
        if p.tipo == "escudo" then
            -- Glow azul
            love.graphics.setBlendMode("add")
            love.graphics.setColor(0, 0.8, 1, 0.3)
            love.graphics.circle("fill", 0, 0, 16)
            love.graphics.setBlendMode("alpha")
            love.graphics.setColor(0, 0.8, 1)
            love.graphics.circle("fill", 0, 0, 8)
            love.graphics.setColor(1, 1, 1)
            love.graphics.circle("line", 0, 0, 10)
        elseif p.tipo == "botiquin" then
            -- Glow Rojo
            love.graphics.setBlendMode("add")
            love.graphics.setColor(1, 0, 0, 0.4)
            love.graphics.circle("fill", 0, 0, 18)
            love.graphics.setBlendMode("alpha")
            
            -- Caja Blanca
            love.graphics.setColor(1, 1, 1)
            love.graphics.rectangle("fill", -12, -10, 24, 20, 4)
            
            -- Cruz Roja
            love.graphics.setColor(1, 0, 0)
            love.graphics.rectangle("fill", -3, -7, 6, 14) -- Vertical
            love.graphics.rectangle("fill", -7, -3, 14, 6) -- Horizontal
            
            -- Borde
            love.graphics.setColor(1, 1, 1)
            love.graphics.rectangle("line", -12, -10, 24, 20, 4)
        elseif p.tipo == "velocidad" then
            -- Glow verde
            love.graphics.setBlendMode("add")
            love.graphics.setColor(0, 1, 0, 0.3)
            love.graphics.circle("fill", 0, 0, 16)
            love.graphics.setBlendMode("alpha")
            love.graphics.setColor(0, 1, 0)
            love.graphics.polygon("fill", 10, 0, -5, -8, -5, 8)
            love.graphics.setColor(1, 1, 1)
            love.graphics.polygon("line", 10, 0, -5, -8, -5, 8)
        elseif p.tipo == "dano" then
            -- Glow naranja
            love.graphics.setBlendMode("add")
            love.graphics.setColor(1, 0.3, 0, 0.3)
            love.graphics.circle("fill", 0, 0, 16)
            love.graphics.setBlendMode("alpha")
            love.graphics.setColor(1, 0.3, 0)
            love.graphics.circle("fill", 0, 0, 8, 4)
            love.graphics.setColor(1, 1, 1)
            love.graphics.circle("line", 0, 0, 10, 4)
        elseif p.tipo == "invencible" then
            -- Glow amarillo
            love.graphics.setBlendMode("add")
            love.graphics.setColor(1, 1, 0, 0.4)
            love.graphics.circle("fill", 0, 0, 18)
            love.graphics.setBlendMode("alpha")
            love.graphics.setColor(1, 1, 0)
            love.graphics.circle("fill", 0, 0, 8, 5)
            love.graphics.setColor(1, 1, 1)
            love.graphics.circle("line", 0, 0, 10, 5)
        end
        love.graphics.pop()
    end
    -- ========================================================
    -- DIBUJADO DE ENEMIGOS MEJORADO (Full Código / No Sprites)
    -- ========================================================
    for _, e in ipairs(enemigos) do
        love.graphics.push()
        love.graphics.translate(e.x, e.y)
        -- Aplicar escala de impacto (squash & stretch)
        love.graphics.scale(e.escalaX, e.escalaY)
        
        -- 1. Sombra simple (Siempre debajo)
        -- Usamos un círculo negro transparente desplazado
        love.graphics.setColor(0, 0, 0, 0.3)
        love.graphics.circle("fill", 5, 5, e.radio * 0.9)

        -- 2. DIBUJAR EL DISEÑO COMPLEJO PROCEDURAL
        -- Llamamos a la función que creamos en el Paso 1
        dibujarEnemigoProcedural(e)
        
        -- 3. Efecto "Flash" al recibir daño (Mejorado)
        -- Si el enemigo fue golpeado, dibujamos un brillo blanco intenso encima de todo
        if e.flash > 0 then
            love.graphics.setBlendMode("add")
            -- La intensidad depende del valor de flash
            love.graphics.setColor(1, 1, 1, e.flash * 2) 
            -- Dibujamos una forma simple brillante que cubre el diseño complejo
            if e.tipo == 3 then
                 -- Para el triángulo, un flash triangular
                 local r = e.radio
                 love.graphics.polygon("fill", 0, r+5, r+5, -r*0.8-5, -r-5, -r*0.8-5)
            else
                 -- Para el resto, un flash circular genérico queda bien
                 love.graphics.circle("fill", 0, 0, e.radio + 5)
            end
            love.graphics.setBlendMode("alpha")
        end
        
        love.graphics.pop()
    end
    
    -- Balas enemigas con glow
    for _, b in ipairs(balasEnemigas) do
        -- Glow naranja
        love.graphics.setBlendMode("add")
        love.graphics.setColor(1, 0.3, 0, 0.4)
        love.graphics.circle("fill", b.x, b.y, 10)
        love.graphics.setBlendMode("alpha")
        -- Bala
        love.graphics.setColor(1, 0.3, 0)
        love.graphics.circle("fill", b.x, b.y, 5)
        -- Core brillante
        love.graphics.setColor(1, 1, 0, 0.8)
        love.graphics.circle("fill", b.x, b.y, 2)
    end
    
    -- Trail/Afterimages del jugador
    for _, t in ipairs(jugador.trail) do
        love.graphics.push()
        love.graphics.translate(t.x, t.y)
        love.graphics.rotate(t.angulo)
        
        local alpha = t.vida / 0.3
        love.graphics.setColor(0, 0.8, 1, alpha * 0.3)
        love.graphics.polygon("fill", 18, 0, -8, -10, -12, -6, -12, 6, -8, 10)
        love.graphics.pop()
    end
    
    -- Jugador: nave espacial con efectos mejorados
    love.graphics.push()
    love.graphics.translate(jugador.x, jugador.y)
    love.graphics.rotate(jugador.angulo)
    love.graphics.scale(jugador.escalaX, jugador.escalaY)
    
    -- Sombra
    love.graphics.setColor(0, 0, 0, 0.4)
    love.graphics.circle("fill", 3, 3, 15)
    
    -- Efectos visuales de power-ups
    if jugador.invencible > 0 then
        love.graphics.setBlendMode("add")
        love.graphics.setColor(1, 1, 0, 0.3 + math.sin(tiempoJuego * 20) * 0.2)
        love.graphics.circle("fill", 0, 0, 25)
        love.graphics.setBlendMode("alpha")
        love.graphics.setColor(1, 1, 0, 0.6 + math.sin(tiempoJuego * 20) * 0.3)
        love.graphics.setLineWidth(3)
        love.graphics.circle("line", 0, 0, 20)
        love.graphics.setLineWidth(1)
    end
    if jugador.escudo > 0 then
        local pulse = 1 + math.sin(tiempoJuego * 5) * 0.1
        love.graphics.setBlendMode("add")
        love.graphics.setColor(0, 0.8, 1, 0.2)
        love.graphics.circle("fill", 0, 0, 22 * pulse)
        love.graphics.setBlendMode("alpha")
        love.graphics.setColor(0, 0.8, 1, 0.4)
        love.graphics.circle("fill", 0, 0, 18 * pulse)
        love.graphics.setColor(0.5, 1, 1, 0.6)
        love.graphics.setLineWidth(2)
        love.graphics.circle("line", 0, 0, 18 * pulse)
        love.graphics.setLineWidth(1)
    end
    
    -- Dibujar nave según clase
    local skinTipo = "basica"
    for _, skin in ipairs(skins) do
        if skin.id == datosGuardados.skinActual then skinTipo = skin.tipo break end
    end
    dibujarNaveVisual(skinTipo)
    
    -- Propulsores genéricos
    love.graphics.setBlendMode("add")
    local thrustSize = math.random(3,5)
    love.graphics.setColor(0, 0.5, 1, 0.4)
    love.graphics.circle("fill", -12, -6, thrustSize + 3)
    love.graphics.circle("fill", -12, 6, thrustSize + 3)
    love.graphics.setColor(0.5, 1, 1, 0.9)
    love.graphics.circle("fill", -12, -6, thrustSize)
    love.graphics.circle("fill", -12, 6, thrustSize)
    love.graphics.setBlendMode("alpha")
    
    love.graphics.pop()

    
    -- DRONES con glow
    if stats.drone.nivel > 0 then
        for _, drone in ipairs(stats.drone.drones) do
            -- Glow verde
            love.graphics.setBlendMode("add")
            love.graphics.setColor(0, 1, 0.5, 0.3)
            love.graphics.circle("fill", drone.x, drone.y, 12)
            love.graphics.setBlendMode("alpha")
            -- Drone
            love.graphics.setColor(0, 0.8, 0.5)
            love.graphics.circle("fill", drone.x, drone.y, 8, 4)
            -- Ojo
            love.graphics.setColor(1, 0, 0, 0.8)
            love.graphics.circle("fill", drone.x, drone.y, 3)
        end
    end
    
    -- Orbitales con glow y trail
    if stats.orbital.nivel > 0 then
        for i=1, stats.orbital.cantidad do
            local a = stats.orbital.angulo + (i * (math.pi*2 / stats.orbital.cantidad))
            local ox = jugador.x + math.cos(a)*stats.orbital.distancia
            local oy = jugador.y + math.sin(a)*stats.orbital.distancia
            
            -- Glow magenta
            love.graphics.setBlendMode("add")
            love.graphics.setColor(1, 0, 1, 0.3)
            love.graphics.circle("fill", ox, oy, 14)
            love.graphics.setBlendMode("alpha")
            
            -- Orbital
            love.graphics.setColor(1, 0, 1)
            love.graphics.circle("fill", ox, oy, 8)
            
            -- Core brillante
            love.graphics.setColor(1, 0.5, 1)
            love.graphics.circle("fill", ox, oy, 5)
            love.graphics.setColor(1, 1, 1, 0.8)
            love.graphics.circle("fill", ox - 2, oy - 2, 2)
        end
    end
    
    -- TORNADO con efecto de vórtice
    if stats.tornado.nivel > 0 then
        for i=0, 20 do
            local ang = stats.tornado.angulo + (i * 0.3)
            local radio = stats.tornado.radio * (1 - i/20)
            local x = jugador.x + math.cos(ang) * radio
            local y = jugador.y + math.sin(ang) * radio
            local alpha = (1 - i/20) * 0.4
            love.graphics.setBlendMode("add")
            love.graphics.setColor(0.5, 1, 0.5, alpha)
            love.graphics.circle("fill", x, y, 8)
            love.graphics.setBlendMode("alpha")
        end
        -- Círculo exterior
        love.graphics.setColor(0.5, 1, 0.5, 0.3)
        love.graphics.setLineWidth(3)
        love.graphics.circle("line", jugador.x, jugador.y, stats.tornado.radio)
        love.graphics.setLineWidth(1)
    end
    
    -- ESPADAS ORBITALES gigantes
    if stats.espada.nivel > 0 then
        for i=1, stats.espada.cantidad do
            local a = stats.espada.angulo + (i * (math.pi*2 / stats.espada.cantidad))
            local ox = jugador.x + math.cos(a)*stats.espada.distancia
            local oy = jugador.y + math.sin(a)*stats.espada.distancia
            
            love.graphics.push()
            love.graphics.translate(ox, oy)
            love.graphics.rotate(a + math.pi/2)
            
            -- Glow rojo
            love.graphics.setBlendMode("add")
            love.graphics.setColor(1, 0, 0, 0.4)
            love.graphics.rectangle("fill", -8, -35, 16, 70)
            love.graphics.setBlendMode("alpha")
            
            -- Hoja de espada
            love.graphics.setColor(0.8, 0.8, 0.9)
            love.graphics.polygon("fill", 0, -30, -6, 20, 0, 25, 6, 20)
            
            -- Filo brillante
            love.graphics.setColor(1, 1, 1, 0.8)
            love.graphics.polygon("fill", 0, -30, -2, 20, 0, 25, 2, 20)
            
            -- Empuñadura
            love.graphics.setColor(0.6, 0.4, 0.2)
            love.graphics.rectangle("fill", -3, 20, 6, 10)
            love.graphics.setColor(1, 0.8, 0)
            love.graphics.rectangle("fill", -5, 22, 10, 2)
            
            love.graphics.pop()
        end
    end
    
    -- BOOMERANGS (Giran muy rápido)
    if stats.boomerang.nivel > 0 then
        for _, b in ipairs(stats.boomerang.proyectiles) do
            love.graphics.push()
            love.graphics.translate(b.x, b.y)
            love.graphics.rotate(tiempoJuego * 25)
            
            -- Glow / Estela de movimiento
            love.graphics.setBlendMode("add")
            love.graphics.setColor(1, 0.6, 0.2, 0.4)
            love.graphics.circle("fill", 0, 0, 15)
            love.graphics.setBlendMode("alpha")
            
            -- El Boomerang (Forma de V)
            love.graphics.setColor(1, 0.8, 0.4)
            love.graphics.polygon("fill", -5, 0, 15, -10, 5, 0, 15, 10)
            
            -- Brillo en las puntas si es eléctrico (Sinergia)
            if stats.boomerang.electrico then
                love.graphics.setColor(0.5, 0.5, 1)
                love.graphics.circle("fill", 15, -10, 3)
                love.graphics.circle("fill", 15, 10, 3)
            end
            
            love.graphics.pop()
        end
    end
    
    -- AGUJEROS NEGROS (Efecto de vórtice oscuro)
    if stats.agujero.nivel > 0 then
        for _, a in ipairs(stats.agujero.activos) do
            local pulse = 1 + math.sin(tiempoJuego * 10) * 0.1
            local rotacion = tiempoJuego * 2
            
            love.graphics.push()
            love.graphics.translate(a.x, a.y)
            
            -- 1. Horizonte de sucesos (Círculo negro central)
            love.graphics.setColor(0, 0, 0)
            love.graphics.circle("fill", 0, 0, stats.agujero.radio * 0.4)
            
            -- 2. Disco de acreción (Espirales moradas/azules)
            love.graphics.rotate(rotacion)
            love.graphics.setBlendMode("add")
            
            -- Espiral 1
            love.graphics.setColor(0.6, 0, 1, 0.6)
            love.graphics.setLineWidth(4)
            love.graphics.arc("line", "open", 0, 0, stats.agujero.radio * 0.8 * pulse, 0, 3.14)
            
            -- Espiral 2 (offset)
            love.graphics.setColor(0, 0.5, 1, 0.6)
            love.graphics.arc("line", "open", 0, 0, stats.agujero.radio * 0.6 * pulse, 3.14, 6.28)
            
            -- 3. Borde de atracción (Línea exterior tenue)
            love.graphics.setLineWidth(1)
            love.graphics.setColor(0.5, 0, 0.5, 0.2)
            love.graphics.circle("line", 0, 0, stats.agujero.radio)
            
            love.graphics.setBlendMode("alpha")
            love.graphics.pop()
        end
    end
    
    -- Textos de daño con sombra y glow
    for _, t in ipairs(textos) do
        -- Sombra
        love.graphics.setColor(0, 0, 0, t.vida * 0.5)
        love.graphics.print(t.txt, t.x + 2, t.y + 2)
        
        -- Glow
        if t.combo then
            -- Texto de combo más grande y llamativo
            love.graphics.push()
            love.graphics.translate(t.x, t.y)
            local scale = 1.5 + math.sin(t.vida * 10) * 0.2
            love.graphics.scale(scale, scale)
            love.graphics.setBlendMode("add")
            love.graphics.setColor(1, 0.5, 0, t.vida * 0.6)
            love.graphics.printf(t.txt, -100, 0, 200, "center")
            love.graphics.setBlendMode("alpha")
            love.graphics.setColor(1, 1, 0)
            love.graphics.printf(t.txt, -100, 0, 200, "center")
            love.graphics.pop()
        elseif t.critico then
            love.graphics.setBlendMode("add")
            love.graphics.setColor(1, 0.5, 0, t.vida * 0.4)
            love.graphics.print(t.txt, t.x, t.y)
            love.graphics.setBlendMode("alpha")
            love.graphics.setColor(1, 0.5, 0)
            love.graphics.print(t.txt, t.x, t.y)
        else
            love.graphics.setBlendMode("add")
            love.graphics.setColor(1, 1, 0, t.vida * 0.3)
            love.graphics.print(t.txt, t.x, t.y)
            love.graphics.setBlendMode("alpha")
            love.graphics.setColor(1, 1, 0)
            love.graphics.print(t.txt, t.x, t.y)
        end
    end
    love.graphics.pop()
    
    -- EFECTO EVENTO: ECLIPSE (Oscuridad total + Linterna)
    if eventos.activo and eventos.tipo == "eclipse" then
        love.graphics.setBlendMode("alpha")
        love.graphics.setColor(0, 0.02, 0.05, 0.85)
        love.graphics.rectangle("fill", camara.x - 100, camara.y - 100, ancho + 200, alto + 200)
        
        love.graphics.setBlendMode("add")
        love.graphics.setColor(0.4, 0.5, 0.8, 0.15)
        love.graphics.circle("fill", jugador.x, jugador.y, 350)
        love.graphics.setColor(0.6, 0.7, 0.9, 0.2)
        love.graphics.circle("fill", jugador.x, jugador.y, 200)
        love.graphics.setColor(0.8, 0.9, 1, 0.3)
        love.graphics.circle("fill", jugador.x, jugador.y, 100)
        love.graphics.setBlendMode("alpha")
    end
    
    -- EFECTO EVENTO: FIEBRE DEL ORO (Brillo dorado en pantalla)
    if eventos.activo and eventos.tipo == "goldrush" then
        love.graphics.setBlendMode("add")
        local pulse = 0.1 + math.sin(tiempoJuego * 5) * 0.05
        love.graphics.setColor(1, 0.8, 0, pulse)
        love.graphics.rectangle("fill", camara.x, camara.y, ancho, alto)
        love.graphics.setBlendMode("alpha")
    end
    
    dibujarUI()
    
    -- Controles táctiles (solo en jugando)
    if estado == "jugando" then
        love.graphics.setColor(0, 0, 0, 0.3)
        
        -- Joystick base
        local j = touch.joystick
        love.graphics.circle("fill", j.x, j.y, j.radio)
        love.graphics.setColor(0, 1, 1, 0.4)
        love.graphics.setLineWidth(3)
        love.graphics.circle("line", j.x, j.y, j.radio)
        
        -- Joystick stick
        if j.activo then
            love.graphics.setColor(0, 1, 1, 0.8)
            love.graphics.circle("fill", j.x + j.dx, j.y + j.dy, 30)
        else
            love.graphics.setColor(0, 1, 1, 0.5)
            love.graphics.circle("fill", j.x, j.y, 30)
        end
        
        -- Botón Dash
        local d = touch.btnDash
        love.graphics.setColor(0, 0, 0, 0.3)
        love.graphics.circle("fill", d.x, d.y, d.radio)
        if d.activo then
            love.graphics.setColor(1, 1, 0, 0.8)
        else
            love.graphics.setColor(1, 1, 0, 0.5)
        end
        love.graphics.setLineWidth(3)
        love.graphics.circle("line", d.x, d.y, d.radio)
        love.graphics.setColor(1, 1, 1)
        love.graphics.printf("DASH", d.x - 25, d.y - 8, 50, "center")
        
        -- Botón Pausa
        local p = touch.btnPausa
        love.graphics.setColor(0, 0, 0, 0.3)
        love.graphics.circle("fill", p.x, p.y, p.radio)
        love.graphics.setColor(1, 0.5, 0, 0.6)
        love.graphics.setLineWidth(2)
        love.graphics.circle("line", p.x, p.y, p.radio)
        love.graphics.setColor(1, 1, 1)
        love.graphics.rectangle("fill", p.x - 8, p.y - 10, 5, 20)
        love.graphics.rectangle("fill", p.x + 3, p.y - 10, 5, 20)
        
        love.graphics.setLineWidth(1)
    end
end

function dibujarUI()
    -- XP Bar con glow
    love.graphics.setColor(0, 0, 0, 0.7)
    love.graphics.rectangle("fill", margenX, margenY, 200, 25, 5, 5)
    love.graphics.setColor(0, 0.3, 0.1)
    love.graphics.rectangle("fill", margenX + 2, margenY + 2, 196, 21, 4, 4)
    -- Glow de XP
    love.graphics.setBlendMode("add")
    love.graphics.setColor(0, 1, 0.3, 0.3)
    love.graphics.rectangle("fill", margenX + 2, margenY + 2, 196 * (jugador.xp / jugador.xpSiguiente), 21, 4, 4)
    love.graphics.setBlendMode("alpha")
    love.graphics.setColor(0, 0.8, 0.2)
    love.graphics.rectangle("fill", margenX + 2, margenY + 2, 196 * (jugador.xp / jugador.xpSiguiente), 21, 4, 4)
    love.graphics.setColor(0, 1, 0.5)
    love.graphics.rectangle("line", margenX, margenY, 200, 25, 5, 5)
    love.graphics.setColor(1, 1, 1)
    love.graphics.print("LVL " .. jugador.nivel, margenX + 10, margenY + 4)
    
    -- HP Bar con glow
    love.graphics.setColor(0, 0, 0, 0.7)
    love.graphics.rectangle("fill", ancho/2 - 100, alto - 25 - margenY, 200, 15, 4, 4)
    love.graphics.setColor(0.2, 0, 0)
    love.graphics.rectangle("fill", ancho/2 - 98, alto - 23 - margenY, 196, 11, 3, 3)
    local hpPercent = jugador.vida / jugador.vidaMax
    -- Glow de HP
    love.graphics.setBlendMode("add")
    if hpPercent < 0.3 then
        love.graphics.setColor(1, 0, 0, 0.5 + math.sin(tiempoJuego * 8) * 0.3)
    else
        love.graphics.setColor(1, 0.3, 0, 0.3)
    end
    love.graphics.rectangle("fill", ancho/2 - 98, alto - 23 - margenY, 196 * hpPercent, 11, 3, 3)
    love.graphics.setBlendMode("alpha")
    love.graphics.setColor(0.9, 0, 0)
    love.graphics.rectangle("fill", ancho/2 - 98, alto - 23 - margenY, 196 * hpPercent, 11, 3, 3)
    love.graphics.setColor(1, 0, 0)
    love.graphics.rectangle("line", ancho/2 - 100, alto - 25 - margenY, 200, 15, 4, 4)
    love.graphics.setColor(1, 1, 1)
    love.graphics.print(math.floor(jugador.vida) .. "/" .. jugador.vidaMax, ancho/2 - 30, alto - 23 - margenY)
    
    -- Stats con fondo
    love.graphics.setColor(0, 0, 0, 0.5)
    love.graphics.rectangle("fill", margenX, margenY + 40, 150, 45, 5, 5)
    love.graphics.setColor(0, 1, 1, 0.3)
    love.graphics.rectangle("line", margenX, margenY + 40, 150, 45, 5, 5)
    love.graphics.setColor(1, 1, 1, 0.9)
    love.graphics.print("Tiempo: " .. math.floor(tiempoJuego) .. "s", margenX + 7, margenY + 45)
    love.graphics.print("Enemigos: " .. enemigosMatados, margenX + 7, margenY + 65)
    
    -- Combo indicator MEJORADO con animaciones
    if combo.kills > 0 then
        local pulse = 1 + math.sin(tiempoJuego * 10) * 0.1
        
        love.graphics.push()
        love.graphics.translate(margenX + 80, margenY + 112)
        love.graphics.scale(combo.animScale, combo.animScale)
        love.graphics.translate(-80, -22)
        
        love.graphics.setColor(0, 0, 0, 0.6)
        love.graphics.rectangle("fill", 0, 0, 160, 45, 5, 5)
        
        -- Glow del combo más intenso
        love.graphics.setBlendMode("add")
        love.graphics.setColor(1, 1, 0, 0.3 * pulse)
        love.graphics.rectangle("fill", 0, 0, 160, 45, 5, 5)
        love.graphics.setBlendMode("alpha")
        
        love.graphics.setColor(1, 1, 0)
        love.graphics.rectangle("line", 0, 0, 160, 45, 5, 5)
        
        -- Texto más grande y prominente
        love.graphics.push()
        love.graphics.translate(80, 10)
        local textScale = 1.2
        love.graphics.scale(textScale, textScale)
        love.graphics.setColor(1, 1, 0)
        love.graphics.printf("x" .. string.format("%.1f", combo.multiplicador), -80, 0, 160, "center")
        love.graphics.pop()
        
        love.graphics.setColor(1, 0.5, 0)
        love.graphics.print(combo.kills .. " kills", 7, 25)
        
        -- Barra de tiempo de combo con glow
        local comboBarWidth = 140 * (combo.timer / combo.tiempoMax)
        love.graphics.setColor(0.3, 0.3, 0, 0.5)
        love.graphics.rectangle("fill", 7, 38, 140, 8, 2, 2)
        love.graphics.setBlendMode("add")
        love.graphics.setColor(1, 1, 0, 0.4)
        love.graphics.rectangle("fill", 7, 38, comboBarWidth, 8, 2, 2)
        love.graphics.setBlendMode("alpha")
        love.graphics.setColor(1, 1, 0)
        love.graphics.rectangle("fill", 7, 38, comboBarWidth, 8, 2, 2)
        
        love.graphics.pop()
    end
    
    -- Indicadores de dirección de daño
    for _, ind in ipairs(danoIndicadores) do
        local alpha = ind.vida / 0.5
        local dist = 80
        local x = ancho/2 + math.cos(ind.angulo) * dist
        local y = alto/2 + math.sin(ind.angulo) * dist
        
        love.graphics.push()
        love.graphics.translate(x, y)
        love.graphics.rotate(ind.angulo)
        
        -- Flecha roja indicando dirección
        love.graphics.setColor(1, 0, 0, alpha * 0.8)
        love.graphics.polygon("fill", 20, 0, -10, -15, -10, 15)
        love.graphics.setColor(1, 1, 0, alpha)
        love.graphics.polygon("line", 20, 0, -10, -15, -10, 15)
        
        love.graphics.pop()
    end
    
    -- Misiones diarias (esquina superior derecha)
    local misionY = margenY + 50
    local misionesActivas = 0
    for i, mision in ipairs(misionesDiarias) do
        if not mision.completada then
            misionesActivas = misionesActivas + 1
        end
    end
    
    if misionesActivas > 0 then
        for i, mision in ipairs(misionesDiarias) do
            if not mision.completada then
                love.graphics.setColor(0, 0, 0, 0.6)
                love.graphics.rectangle("fill", ancho - 220, misionY, 200, 35, 4, 4)
                love.graphics.setColor(0, 1, 1, 0.3)
                love.graphics.rectangle("line", ancho - 220, misionY, 200, 35, 4, 4)
                
                love.graphics.setColor(1, 1, 1)
                love.graphics.print(mision.nombre, ancho - 210, misionY + 5)
                love.graphics.setColor(0, 1, 0.5)
                love.graphics.print(mision.progreso .. "/" .. mision.objetivo, ancho - 210, misionY + 20)
                
                -- Barra de progreso
                local progBar = 180 * (mision.progreso / mision.objetivo)
                love.graphics.setColor(0.2, 0.2, 0.2)
                love.graphics.rectangle("fill", ancho - 210, misionY + 30, 180, 3)
                love.graphics.setColor(0, 1, 0.5)
                love.graphics.rectangle("fill", ancho - 210, misionY + 30, math.min(progBar, 180), 3)
                
                misionY = misionY + 40
            end
        end
    end
    
    -- Dash cooldown/cargas
    love.graphics.setColor(0, 0, 0, 0.6)
    love.graphics.rectangle("fill", margenX, margenY + 147, 120, 22, 4, 4)
    love.graphics.setColor(0, 1, 1, 0.3)
    love.graphics.rectangle("line", margenX, margenY + 147, 120, 22, 4, 4)
    
    if jugador.dashCargas > 0 then
        love.graphics.setBlendMode("add")
        love.graphics.setColor(0, 1, 0, 0.3)
        love.graphics.rectangle("fill", margenX, margenY + 147, 120, 22, 4, 4)
        love.graphics.setBlendMode("alpha")
        love.graphics.setColor(0, 1, 0)
        love.graphics.print("DASH: " .. jugador.dashCargas .. "/" .. jugador.dashCargasMax, margenX + 7, margenY + 150)
    else
        love.graphics.setColor(1, 0.5, 0)
        love.graphics.print("DASH: " .. string.format("%.1f", jugador.dashCooldown) .. "s", margenX + 7, margenY + 150)
        local barWidth = 100 * (1 - jugador.dashCooldown / jugador.dashCooldownMax)
        love.graphics.setColor(0, 0.3, 0.3)
        love.graphics.rectangle("fill", margenX + 7, margenY + 164, 100, 4, 2, 2)
        love.graphics.setColor(0, 1, 1)
        love.graphics.rectangle("fill", margenX + 7, margenY + 164, barWidth, 4, 2, 2)
    end
    
    -- Indicador modo desarrollador
    if modoDev then
        love.graphics.setColor(0, 0, 0, 0.8)
        love.graphics.rectangle("fill", ancho - 160 - margenX, alto - 35 - margenY, 155, 30, 5, 5)
        love.graphics.setBlendMode("add")
        love.graphics.setColor(1, 0, 0, 0.3)
        love.graphics.rectangle("fill", ancho - 160 - margenX, alto - 35 - margenY, 155, 30, 5, 5)
        love.graphics.setBlendMode("alpha")
        love.graphics.setColor(1, 0, 0)
        love.graphics.rectangle("line", ancho - 160 - margenX, alto - 35 - margenY, 155, 30, 5, 5)
        love.graphics.setColor(1, 1, 0)
        love.graphics.print("[DEV MODE ON]", ancho - 150 - margenX, alto - 28 - margenY)
    end
    
    -- Oleada info
    if oleada.activa then
        love.graphics.setColor(0, 0, 0, 0.7)
        love.graphics.rectangle("fill", ancho/2 - 100, 10, 200, 30, 5, 5)
        love.graphics.setBlendMode("add")
        love.graphics.setColor(1, 0, 0, 0.3)
        love.graphics.rectangle("fill", ancho/2 - 100, 10, 200, 30, 5, 5)
        love.graphics.setBlendMode("alpha")
        love.graphics.setColor(1, 0, 0)
        love.graphics.rectangle("line", ancho/2 - 100, 10, 200, 30, 5, 5)
        love.graphics.setColor(1, 1, 1)
        love.graphics.printf("¡OLEADA! Quedan: " .. oleada.enemigosRestantes, ancho/2 - 100, 17, 200, "center")
    elseif oleada.aviso > 0 then
        local pulse = 1 + math.sin(tiempoJuego * 10) * 0.2
        love.graphics.push()
        love.graphics.translate(ancho/2, 50)
        love.graphics.scale(pulse, pulse)
        love.graphics.setColor(1, 1, 0)
        love.graphics.printf("¡OLEADA EN " .. math.ceil(oleada.timer) .. "s!", -100, 0, 200, "center")
        love.graphics.pop()
    end
    
    -- Evento activo
    if eventos.activo then
        love.graphics.setColor(0, 0, 0, 0.7)
        love.graphics.rectangle("fill", ancho/2 - 120, 45, 240, 30, 5, 5)
        love.graphics.setBlendMode("add")
        if eventos.tipo == "eclipse" then
            love.graphics.setColor(0.2, 0.2, 0.5, 0.3)
        elseif eventos.tipo == "goldrush" then
            love.graphics.setColor(1, 0.84, 0, 0.3)
        else
            love.graphics.setColor(1, 0.5, 1, 0.3)
        end
        love.graphics.rectangle("fill", ancho/2 - 120, 45, 240, 30, 5, 5)
        love.graphics.setBlendMode("alpha")
        if eventos.tipo == "eclipse" then
            love.graphics.setColor(0.5, 0.5, 1)
        elseif eventos.tipo == "goldrush" then
            love.graphics.setColor(1, 0.84, 0)
        else
            love.graphics.setColor(1, 0.5, 1)
        end
        love.graphics.rectangle("line", ancho/2 - 120, 45, 240, 30, 5, 5)
        love.graphics.setColor(1, 1, 1)
        local nombre = eventos.tipo == "meteoros" and "METEOROS" 
            or eventos.tipo == "gigantes" and "GIGANTES" 
            or eventos.tipo == "cofres" and "TESORO"
            or eventos.tipo == "eclipse" and "ECLIPSE"
            or eventos.tipo == "goldrush" and "FIEBRE ORO"
            or "EVENTO"
        love.graphics.printf("¡" .. nombre .. "! " .. math.ceil(eventos.timer) .. "s", ancho/2 - 120, 52, 240, "center")
    end
    
    -- Power-up timers con iconos y glow
    local yOffset = margenY + 177
    if jugador.invencible > 0 then
        love.graphics.setColor(0, 0, 0, 0.6)
        love.graphics.rectangle("fill", margenX, yOffset - 2, 200, 22, 4, 4)
        love.graphics.setBlendMode("add")
        love.graphics.setColor(1, 1, 0, 0.3)
        love.graphics.rectangle("fill", margenX, yOffset - 2, 200, 22, 4, 4)
        love.graphics.setBlendMode("alpha")
        love.graphics.setColor(1, 1, 0)
        love.graphics.circle("fill", margenX + 12, yOffset + 8, 6, 5)
        love.graphics.print("INVENCIBLE: " .. math.ceil(jugador.invencible) .. "s", margenX + 27, yOffset)
        yOffset = yOffset + 25
    end
    if jugador.escudo > 0 then
        love.graphics.setColor(0, 0, 0, 0.6)
        love.graphics.rectangle("fill", margenX, yOffset - 2, 200, 22, 4, 4)
        love.graphics.setBlendMode("add")
        love.graphics.setColor(0, 0.8, 1, 0.3)
        love.graphics.rectangle("fill", margenX, yOffset - 2, 200, 22, 4, 4)
        love.graphics.setBlendMode("alpha")
        love.graphics.setColor(0, 0.8, 1)
        love.graphics.circle("fill", margenX + 12, yOffset + 8, 6)
        love.graphics.print("ESCUDO: " .. math.ceil(jugador.escudo) .. "s", margenX + 27, yOffset)
        yOffset = yOffset + 25
    end
    if jugador.velocidadTimer then
        love.graphics.setColor(0, 0, 0, 0.6)
        love.graphics.rectangle("fill", margenX, yOffset - 2, 200, 22, 4, 4)
        love.graphics.setBlendMode("add")
        love.graphics.setColor(0, 1, 0, 0.3)
        love.graphics.rectangle("fill", margenX, yOffset - 2, 200, 22, 4, 4)
        love.graphics.setBlendMode("alpha")
        love.graphics.setColor(0, 1, 0)
        love.graphics.polygon("fill", margenX + 17, yOffset + 8, margenX + 7, yOffset + 3, margenX + 7, yOffset + 13)
        love.graphics.print("VELOCIDAD x2: " .. math.ceil(jugador.velocidadTimer) .. "s", margenX + 27, yOffset)
        yOffset = yOffset + 25
    end
    if jugador.danoTimer then
        love.graphics.setColor(0, 0, 0, 0.6)
        love.graphics.rectangle("fill", margenX, yOffset - 2, 200, 22, 4, 4)
        love.graphics.setBlendMode("add")
        love.graphics.setColor(1, 0.3, 0, 0.3)
        love.graphics.rectangle("fill", margenX, yOffset - 2, 200, 22, 4, 4)
        love.graphics.setBlendMode("alpha")
        love.graphics.setColor(1, 0.3, 0)
        love.graphics.circle("fill", margenX + 12, yOffset + 8, 6, 4)
        love.graphics.print("DAÑO x2: " .. math.ceil(jugador.danoTimer) .. "s", margenX + 27, yOffset)
    end
    
    if estado == "levelup" then
        -- 1. Fondo Oscuro
        love.graphics.setColor(0, 0, 0, 0.95)
        love.graphics.rectangle("fill", 0, 0, ancho, alto)
        
        -- 2. Título
        love.graphics.setColor(ui.accent)
        love.graphics.setFont(love.graphics.newFont(24))
        love.graphics.printf("¡NIVEL SUBIDO!", 0, 20, ancho, "center")
        love.graphics.setFont(love.graphics.newFont(16))
        love.graphics.setColor(1, 1, 1)
        love.graphics.printf("Elige una mejora", 0, 50, ancho, "center")

        -- 3. CÁLCULO DINÁMICO DE TAMAÑOS (RESPONSIVE)
        -- Reservamos espacio: 70px arriba (título) y 70px abajo (reroll)
        local espacioDisponible = alto - 140 
        local gap = 10 -- Espacio entre tarjetas
        -- Altura por tarjeta: (Espacio - 2 huecos) / 3 tarjetas
        local cardH = (espacioDisponible - (gap * 2)) / 3
        
        -- Limitamos para que no sean gigantes en PC ni enanas en móvil
        cardH = math.min(110, math.max(60, cardH)) 
        
        -- Centramos el bloque verticalmente
        local totalH = (cardH * 3) + (gap * 2)
        local startY = (alto - 70 - totalH) / 2 + 35 -- +35 para compensar título
        local cardW = ancho - 60 -- Margen lateral 30px

        for i, op in ipairs(opciones) do
            local y = startY + (i-1) * (cardH + gap)
            
            -- Fondo y Borde
            if i == seleccion then 
                love.graphics.setColor(ui.accent[1], ui.accent[2], ui.accent[3], 0.2)
                love.graphics.rectangle("fill", 30, y, cardW, cardH, 8)
                love.graphics.setColor(ui.accent)
            else
                love.graphics.setColor(0.1, 0.1, 0.15, 0.9)
                love.graphics.rectangle("fill", 30, y, cardW, cardH, 8)
                love.graphics.setColor(0.4, 0.4, 0.5)
            end
            
            love.graphics.setLineWidth(2)
            love.graphics.rectangle("line", 30, y, cardW, cardH, 8)
            love.graphics.setLineWidth(1)
            
            -- Texto (Ajustado verticalmente)
            love.graphics.setColor(1, 1, 1)
            love.graphics.setFont(love.graphics.newFont(18))
            love.graphics.print(op.nombre, 45, y + 10)
            
            love.graphics.setColor(0.8, 0.8, 0.8)
            love.graphics.setFont(love.graphics.newFont(12)) -- Fuente más pequeña para descripción
            -- Ajustamos el ancho del texto para que no se salga
            love.graphics.printf(op.desc, 45, y + 35, cardW - 30, "left")
        end
        love.graphics.setFont(love.graphics.newFont(16))

        -- 4. Botón Reroll (Anclado abajo)
        local btnRerollH = 50
        local btnRerollY = alto - btnRerollH - 15 -- Siempre 15px desde abajo
        
        if rerollDisponible then
            love.graphics.setColor(1, 0.5, 0, 0.2)
            love.graphics.rectangle("fill", ancho/2 - 80, btnRerollY, 160, btnRerollH, 8)
            love.graphics.setColor(1, 0.5, 0)
            love.graphics.rectangle("line", ancho/2 - 80, btnRerollY, 160, btnRerollH, 8)
            love.graphics.setColor(1, 1, 1)
            love.graphics.printf("🎲 REROLL", ancho/2 - 80, btnRerollY + 15, 160, "center")
        else
            love.graphics.setColor(0.2, 0.2, 0.2, 0.5)
            love.graphics.rectangle("fill", ancho/2 - 80, btnRerollY, 160, btnRerollH, 8)
            love.graphics.setColor(0.5, 0.5, 0.5)
            love.graphics.printf("AGOTADO", ancho/2 - 80, btnRerollY + 15, 160, "center")
        end
    end
    
    if estado == "pausa" then
        -- 1. FONDO CON EFECTO DE REJILLA (Overlay)
        love.graphics.setColor(0.05, 0.05, 0.08, 0.98)
        love.graphics.rectangle("fill", 0, 0, ancho, alto)
        
        -- Rejilla decorativa
        love.graphics.setLineWidth(1)
        love.graphics.setColor(ui.accent[1], ui.accent[2], ui.accent[3], 0.05)
        local gridSize = 40
        for x = 0, ancho, gridSize do love.graphics.line(x, 0, x, alto) end
        for y = 0, alto, gridSize do love.graphics.line(0, y, ancho, y) end

        -- 2. ENCABEZADO FIJO
        love.graphics.setColor(ui.accent)
        love.graphics.setFont(fuentes.titulo) -- OPTIMIZADO
        love.graphics.printf("SISTEMA DETENIDO", 0, 30, ancho, "center")
        love.graphics.setColor(ui.textDim)
        love.graphics.setFont(fuentes.peque) -- OPTIMIZADO
        love.graphics.printf("- SIMULACIÓN EN PAUSA -", 0, 65, ancho, "center")

        -- 3. ÁREA DE CONTENIDO (SCROLL)
        local topMargin = 100
        local bottomMargin = 140 
        local contentHeight = alto - topMargin - bottomMargin
        
        love.graphics.setScissor(0, topMargin, ancho, contentHeight)
        
        local y = topMargin - scrollPausa
        local cx = 20 
        local cw = ancho - 40 
        
        -- A. TARJETAS DE ESTADÍSTICAS (HUD)
        -- Solo dibujamos si es visible (aunque esto suele estar arriba siempre)
        if y + 80 > topMargin and y < alto - bottomMargin then
            local statH = 80
            love.graphics.setColor(0, 0, 0, 0.6)
            love.graphics.rectangle("fill", cx, y, cw, statH, 10)
            love.graphics.setColor(ui.accent[1], ui.accent[2], ui.accent[3], 0.3)
            love.graphics.rectangle("line", cx, y, cw, statH, 10)
            
            -- Datos
            local colW = cw / 3
            love.graphics.setFont(fuentes.peque)
            
            -- Tiempo
            love.graphics.setColor(ui.textDim); love.graphics.printf("TIEMPO", cx, y+15, colW, "center")
            love.graphics.setColor(ui.accent); love.graphics.setFont(fuentes.grande)
            local mins = math.floor(tiempoJuego/60)
            local secs = math.floor(tiempoJuego%60)
            love.graphics.printf(string.format("%02d:%02d", mins, secs), cx, y+35, colW, "center")
            
            -- Kills
            love.graphics.setFont(fuentes.peque)
            love.graphics.setColor(ui.textDim); love.graphics.printf("BAJAS", cx + colW, y+15, colW, "center")
            love.graphics.setColor(1, 0.2, 0.2); love.graphics.setFont(fuentes.grande)
            love.graphics.printf(enemigosMatados, cx + colW, y+35, colW, "center")
            
            -- Oro
            love.graphics.setFont(fuentes.peque)
            love.graphics.setColor(ui.textDim); love.graphics.printf("ORO GANADO", cx + colW*2, y+15, colW, "center")
            love.graphics.setColor(1, 0.84, 0); love.graphics.setFont(fuentes.grande)
            love.graphics.printf(monedasPartida, cx + colW*2, y+35, colW, "center")
        end
        y = y + 110 -- Incrementamos Y fuera del if

        -- B. SECCIÓN ARMAS
        if y > topMargin - 50 and y < alto - bottomMargin then
            love.graphics.setFont(fuentes.grande)
            love.graphics.setColor(ui.accent)
            love.graphics.print("ARSENAL ACTIVO", cx + 5, y)
            love.graphics.setColor(ui.accent[1], ui.accent[2], ui.accent[3], 0.5)
            love.graphics.line(cx, y + 25, cx + 200, y + 25)
        end
        y = y + 40
        
        local armasActivas = {
            {n="Pistola", d=stats.pistola}, {n="Aura", d=stats.aura}, 
            {n="Orbital", d=stats.orbital}, {n="Láser", d=stats.laser}, 
            {n="Misiles", d=stats.misil}, {n="Escopeta", d=stats.escopeta},
            {n="Rayo", d=stats.rayo}, {n="Lanzallamas", d=stats.flamethrower},
            {n="Bombas", d=stats.bomba}, {n="Drones", d=stats.drone},
            {n="Shuriken", d=stats.shuriken}, {n="Tornado", d=stats.tornado},
            {n="Espada", d=stats.espada}, {n="Agujero Negro", d=stats.agujero},
            {n="Boomerang", d=stats.boomerang}, {n="Cadena", d=stats.cadena}
        }
        
        local armasEncontradas = false
        
        for _, item in ipairs(armasActivas) do
            if item.d and item.d.nivel > 0 then
                armasEncontradas = true
                
                -- OPTIMIZACIÓN: Culling (Solo dibujar si es visible)
                if y > topMargin - 60 and y < alto - bottomMargin then
                    -- Fondo
                    love.graphics.setColor(0.1, 0.12, 0.15, 0.8)
                    love.graphics.rectangle("fill", cx, y, cw, 50, 5)
                    
                    -- Indicador lateral
                    local progress = math.min(1, item.d.nivel / 5)
                    if item.d.nivel >= 5 then love.graphics.setColor(1, 0.8, 0) else love.graphics.setColor(ui.accent) end
                    love.graphics.rectangle("fill", cx, y, 5, 50, 5) 
                    
                    -- Nombre Arma
                    love.graphics.setColor(1, 1, 1)
                    love.graphics.setFont(fuentes.normal) -- OPTIMIZADO
                    love.graphics.print(item.n, cx + 20, y + 15)
                    
                    -- Barra de Nivel Visual
                    local barW = 100
                    local barX = cx + cw - barW - 20
                    love.graphics.setColor(0, 0, 0, 0.5)
                    love.graphics.rectangle("fill", barX, y + 20, barW, 10, 5)
                    
                    if item.d.nivel >= 5 then love.graphics.setColor(1, 0.8, 0) else love.graphics.setColor(ui.accent) end
                    love.graphics.rectangle("fill", barX, y + 20, barW * progress, 10, 5)
                    
                    love.graphics.setColor(0.7, 0.7, 0.7)
                    love.graphics.setFont(fuentes.peque) -- OPTIMIZADO
                    love.graphics.print("NV." .. item.d.nivel, barX - 40, y + 18)
                end
                -- Incrementamos Y siempre
                y = y + 60
            end
        end
        
        if not armasEncontradas then
            if y > topMargin - 50 and y < alto - bottomMargin then
                love.graphics.setColor(ui.textDim)
                love.graphics.setFont(fuentes.normal)
                love.graphics.printf("No tienes armas equipadas", cx, y, cw, "center")
            end
            y = y + 40
        end
        
        -- C. SECCIÓN SINERGIAS
        y = y + 20
        if y > topMargin - 50 and y < alto - bottomMargin then
            love.graphics.setFont(fuentes.grande)
            love.graphics.setColor(1, 0.5, 1) 
            love.graphics.print("ESTADO DE SINERGIAS", cx + 5, y)
            love.graphics.setColor(1, 0.5, 1, 0.5)
            love.graphics.line(cx, y + 25, cx + 200, y + 25)
        end
        y = y + 40
        
        for _, sin in ipairs(sinergias) do
            -- OPTIMIZACIÓN: Culling
            if y > topMargin - 70 and y < alto - bottomMargin then
                local cumpleReq = false
                if sin.req then cumpleReq = sin.req() end
                
                local bgColor, borderColor, textColor
                if sin.aplicada then
                    bgColor = {0.1, 0.05, 0.1, 0.8}; borderColor = {1, 0.5, 1, 0.8}; textColor = {1, 0.6, 1}
                elseif cumpleReq then
                    bgColor = {0.1, 0.1, 0, 0.5}; borderColor = {1, 1, 0, 0.5}; textColor = {1, 1, 0.8}
                else
                    bgColor = {0.05, 0.05, 0.05, 0.5}; borderColor = {0.3, 0.3, 0.3, 0.3}; textColor = {0.5, 0.5, 0.5}
                end
                
                -- Dibujar Caja
                love.graphics.setColor(bgColor)
                love.graphics.rectangle("fill", cx, y, cw, 60, 5)
                love.graphics.setColor(borderColor)
                love.graphics.rectangle("line", cx, y, cw, 60, 5)
                
                -- Icono y Nombre
                local icono = "[?]"
                if sin.aplicada then icono = "[ACTIVA]" elseif cumpleReq then icono = "[LISTA]" else icono = "[BLOQ]" end
                
                love.graphics.setColor(textColor)
                love.graphics.setFont(fuentes.normal) -- OPTIMIZADO
                love.graphics.print(icono .. " " .. sin.nombre, cx + 15, y + 8)
                
                -- Descripción
                love.graphics.setFont(fuentes.peque) -- OPTIMIZADO
                if sin.aplicada then
                    love.graphics.setColor(0.8, 0.8, 0.8)
                    love.graphics.print(sin.desc, cx + 15, y + 35)
                else
                    love.graphics.setColor(0.6, 0.6, 0.6)
                    local textoReq = sin.reqTexto or "Requisitos desconocidos"
                    love.graphics.print("REQ: " .. textoReq, cx + 15, y + 35)
                end
            end
            -- Incrementamos Y siempre
            y = y + 70
        end
        
        y = y + 50 
        love.graphics.setScissor() -- FIN DEL ÁREA DE SCROLL

        -- 4. BOTONES FIJOS (Sin cambios, pero usando fuentes optimizadas)
        local btnH = 50
        local btnContY = alto - bottomMargin + 20
        local btnExitY = btnContY + btnH + 15
        
        -- Botón CONTINUAR
        love.graphics.setColor(ui.accent2[1], ui.accent2[2], ui.accent2[3], 0.2)
        love.graphics.rectangle("fill", cx, btnContY, cw, btnH, 8)
        love.graphics.setColor(ui.accent2)
        love.graphics.setLineWidth(2)
        love.graphics.rectangle("line", cx, btnContY, cw, btnH, 8)
        love.graphics.setColor(1, 1, 1)
        love.graphics.setFont(fuentes.grande) -- OPTIMIZADO
        love.graphics.printf("▶ REANUDAR MISIÓN", cx, btnContY + 10, cw, "center")
        
        -- Botón SALIR
        love.graphics.setColor(1, 0.2, 0.2, 0.1)
        love.graphics.rectangle("fill", cx, btnExitY, cw, btnH, 8)
        love.graphics.setColor(1, 0.2, 0.2, 0.5)
        love.graphics.rectangle("line", cx, btnExitY, cw, btnH, 8)
        love.graphics.setColor(1, 0.4, 0.4)
        love.graphics.setFont(fuentes.normal) -- OPTIMIZADO
        love.graphics.printf("ABANDONAR Y SALIR", cx, btnExitY + 15, cw, "center")
        
        love.graphics.setLineWidth(1)
        love.graphics.setFont(fuentes.normal)
    end
    
    if estado == "gameover" then
        love.graphics.setColor(0, 0, 0, 0.95)
        love.graphics.rectangle("fill", 0, 0, ancho, alto)
        love.graphics.setColor(1, 0.2, 0.2)
        love.graphics.printf("GAME OVER", 0, alto/2 - 140, ancho, "center")
        love.graphics.setColor(1, 1, 1)
        love.graphics.printf("Sobreviviste: " .. math.floor(tiempoJuego) .. " segundos", 0, alto/2 - 80, ancho, "center")
        love.graphics.printf("Nivel alcanzado: " .. jugador.nivel, 0, alto/2 - 50, ancho, "center")
        love.graphics.printf("Enemigos eliminados: " .. enemigosMatados, 0, alto/2 - 20, ancho, "center")
        love.graphics.printf("Daño total: " .. math.floor(danoTotal), 0, alto/2 + 10, ancho, "center")
        
        -- Monedas ganadas
        love.graphics.setColor(1, 1, 0)
        love.graphics.printf("¡Ganaste " .. monedasPartida .. " monedas!", 0, alto/2 + 50, ancho, "center")
        love.graphics.setColor(0.7, 0.7, 0.7)
        love.graphics.printf("Total: " .. datosGuardados.monedas .. " monedas", 0, alto/2 + 75, ancho, "center")
        
        love.graphics.setColor(0.5, 0.5, 0.5)
        love.graphics.printf("PC: R/ENTER | Gamepad: A/START | Toca la pantalla para volver al menú", 0, alto/2 + 120, ancho, "center")
    end
end

-- =====================================================
-- FUNCIÓN DE FONDO PROCEDURAL (VERSIÓN INFINITA MEJORADA)
-- =====================================================
-- =====================================================
-- FUNCIÓN DE FONDO PROCEDURAL (VERSIÓN SUTIL / LOW PROFILE)
-- =====================================================
function dibujarFondoProcedural()
    -- 1. Calcular límites visibles + Margen dinámico
    local visibleW = ancho / zoomJuego
    local visibleH = alto / zoomJuego
    local padX = visibleW * 0.5 
    local padY = visibleH * 0.5
    
    local viewX1 = camara.x - (visibleW / 2) - padX
    local viewY1 = camara.y - (visibleH / 2) - padY
    local viewX2 = camara.x + (visibleW / 2) + padX
    local viewY2 = camara.y + (visibleH / 2) + padY

    -----------------------------------------------------
    -- TEMA 1: CIUDAD NEÓN (Grid muy sutil)
    -----------------------------------------------------
    if nivelSeleccionado == 1 then
        local cellSize = 150
        local colorBase = listaNiveles[1].colores.bg
        love.graphics.clear(colorBase)

        love.graphics.setBlendMode("add")

        local startX = math.floor(viewX1 / cellSize) * cellSize
        local endX   = math.floor(viewX2 / cellSize) * cellSize
        local startY = math.floor(viewY1 / cellSize) * cellSize
        local endY   = math.floor(viewY2 / cellSize) * cellSize

        -- CAMBIO: Opacidad bajada a 0.05 (5%) - Apenas visible
        love.graphics.setLineWidth(1) -- Línea más fina
        love.graphics.setColor(0.1, 0.8, 1, 0.05) 
        
        for x = startX, endX, cellSize do love.graphics.line(x, viewY1, x, viewY2) end
        for y = startY, endY, cellSize do love.graphics.line(viewX1, y, viewX2, y) end

        -- CAMBIO: Cruces bajadas a 0.1 (10%)
        love.graphics.setColor(0.5, 1, 1, 0.1)
        love.graphics.setLineWidth(2)
        for x = startX, endX, cellSize do
            for y = startY, endY, cellSize do
                if (x/cellSize + y/cellSize) % 2 == 0 then
                    local s = 8 -- Cruz un poco más pequeña
                    love.graphics.line(x - s, y, x + s, y)
                    love.graphics.line(x, y - s, x, y + s)
                end
            end
        end

        love.graphics.setLineWidth(1)
        love.graphics.setBlendMode("alpha")

    -----------------------------------------------------
    -- TEMA 2: DESIERTO ROJO (Terreno oscuro y apagado)
    -----------------------------------------------------
    elseif nivelSeleccionado == 2 then
        local colorBase = listaNiveles[2].colores.bg
        love.graphics.clear(colorBase)
        
        local patchSize = 200 
        
        local startX = math.floor(viewX1 / patchSize) * patchSize
        local endX   = viewX2
        local startY = math.floor(viewY1 / patchSize) * patchSize
        local endY   = viewY2

        -- CAMBIO: Color muy transparente (0.15) para que no contraste tanto
        love.graphics.setColor(0.5, 0.3, 0.2, 0.15) 

        for x = startX, endX, patchSize do
            for y = startY, endY, patchSize do
                local seed = math.floor(x * 73856093 + y * 19349663)
                love.math.setRandomSeed(seed)
                local chance = love.math.random()
                
                if chance > 0.6 then 
                    local r = love.math.random(15, 40)
                    local ox = love.math.random(0, patchSize)
                    local oy = love.math.random(0, patchSize)
                    
                    -- Línea fina y oscura para los cráteres
                    love.graphics.setLineWidth(2)
                    love.graphics.circle("line", x + ox, y + oy, r, 7) 
                elseif chance < 0.3 then 
                     for i=1, 3 do -- Menos piedras
                        local r = love.math.random(2, 4)
                        -- Piedras con relleno muy suave
                        love.graphics.setColor(0.5, 0.3, 0.2, 0.1)
                        love.graphics.circle("fill", x + love.math.random(patchSize), y + love.math.random(patchSize), r, 5)
                        -- Restaurar color de borde para la siguiente iteración
                        love.graphics.setColor(0.5, 0.3, 0.2, 0.15) 
                     end
                end
            end
        end
        love.graphics.setLineWidth(1)
        love.math.setRandomSeed(os.time())

    -----------------------------------------------------
    -- TEMA 3: EL VACÍO (Estrellas lejanas y tenues)
    -----------------------------------------------------
    elseif nivelSeleccionado >= 3 then
        love.graphics.clear(0.02, 0.02, 0.05) 

        local sectorSize = 400
        
        local startX = math.floor(viewX1 / sectorSize) * sectorSize
        local endX   = viewX2
        local startY = math.floor(viewY1 / sectorSize) * sectorSize
        local endY   = viewY2

        love.graphics.setBlendMode("add")

        for x = startX, endX, sectorSize do
            for y = startY, endY, sectorSize do
                local seed = math.floor(x * 134533 + y * 456789)
                love.math.setRandomSeed(seed)
                
                -- Menos estrellas (10-15) y mucho más tenues
                local numStars = love.math.random(10, 15)
                for i=1, numStars do
                    local px = x + love.math.random(0, sectorSize)
                    local py = y + love.math.random(0, sectorSize)
                    local s = love.math.random(1, 2)
                    -- CAMBIO: Brillo reducido (0.1 a 0.3)
                    local b = love.math.random(0.1, 0.3) 
                    
                    if love.math.random() > 0.5 then
                         love.graphics.setColor(0.6, 0.7, 1, b) 
                    else
                         love.graphics.setColor(1, 1, 1, b) 
                    end
                    love.graphics.circle("fill", px, py, s)
                end

                -- Nebulosa apenas visible (0.05 de opacidad)
                if love.math.random() > 0.8 then
                    local px = x + love.math.random(0, sectorSize)
                    local py = y + love.math.random(0, sectorSize)
                    love.graphics.setColor(0.5, 0, 1, 0.05) 
                    love.graphics.circle("fill", px, py, love.math.random(50, 100))
                end
            end
        end
        love.graphics.setBlendMode("alpha")
        love.math.setRandomSeed(os.time())
    end
end

function dibujarMenu()
    -- Actualizar dimensiones por si giró la pantalla (Móvil)
    ancho, alto = love.graphics.getDimensions()
    
    -- 1. Fondo General
    love.graphics.clear(ui.bg)
    
    -- Partículas de fondo (Solo en el área de contenido)
    for i=1, 30 do
        local x = (i * 47 + tiempoJuego * 10) % (ancho - ui.barWidth) + ui.barWidth
        local y = (i * 73 + tiempoJuego * 5) % alto
        love.graphics.setColor(1, 1, 1, 0.05)
        love.graphics.circle("fill", x, y, math.random(1,3))
    end

    -- ==========================================
    -- 2. BARRA LATERAL (Dinámica y Responsive)
    -- ==========================================
    love.graphics.setColor(ui.sidebar)
    love.graphics.rectangle("fill", 0, 0, ui.barWidth, alto)
    love.graphics.setColor(ui.accent[1], ui.accent[2], ui.accent[3], 0.3)
    love.graphics.line(ui.barWidth, 0, ui.barWidth, alto)

    -- CÁLCULO DINÁMICO DE POSICIONES (Para que no se corten en móvil)
    local numIconos = 6
    local espacioDisponible = alto - 40 -- Margen vertical
    local altoIcono = 60
    -- Calculamos el espacio entre centros de iconos
    local spacing = math.min(80, espacioDisponible / numIconos) 
    -- Centramos verticalmente todo el bloque de iconos
    local startY = (alto - (spacing * numIconos)) / 2 + (spacing / 2)

    for i, tab in ipairs(iconosMenu) do
        local y = startY + (i-1) * spacing
        local centerX = ui.barWidth / 2
        local centerY = y
        
        -- Indicador de selección
        if i == menuTab then
            love.graphics.setColor(ui.accent)
            love.graphics.rectangle("fill", 0, y - altoIcono/2, 4, altoIcono)
            love.graphics.setColor(ui.accent[1], ui.accent[2], ui.accent[3], 0.1)
            love.graphics.rectangle("fill", 4, y - altoIcono/2, ui.barWidth-4, altoIcono)
            love.graphics.setColor(ui.accent) -- Icono activo
        else
            love.graphics.setColor(ui.textDim) -- Icono inactivo
        end

        -- DIBUJO DE ICONOS (Procedurales)
        love.graphics.setLineWidth(2)
        if i == 1 then -- PLAY (Triángulo)
            love.graphics.polygon("line", centerX-6, centerY-8, centerX-6, centerY+8, centerX+8, centerY)
        elseif i == 2 then -- MEJORAS (Rayo)
            love.graphics.polygon("line", centerX, centerY-8, centerX-6, centerY+2, centerX+6, centerY+2)
            love.graphics.line(centerX, centerY+2, centerX, centerY+8)
        elseif i == 3 then -- LOGROS (Copa)
            love.graphics.circle("line", centerX, centerY-2, 6)
            love.graphics.line(centerX-4, centerY+6, centerX+4, centerY+6)
        elseif i == 4 then -- RECORDS (Barras)
            love.graphics.line(centerX-6, centerY+6, centerX-6, centerY)
            love.graphics.line(centerX, centerY+6, centerX, centerY-6)
            love.graphics.line(centerX+6, centerY+6, centerX+6, centerY-3)
        elseif i == 5 then -- TIENDA (Bolsa)
            love.graphics.rectangle("line", centerX-7, centerY-4, 14, 12)
            love.graphics.arc("line", "open", centerX, centerY-4, 4, 3.14, 0)
        elseif i == 6 then -- AJUSTES (Engranaje)
            love.graphics.circle("line", centerX, centerY, 6)
            love.graphics.circle("fill", centerX, centerY, 2) -- Corregido point -> circle
        end
        love.graphics.setLineWidth(1)
    end

    -- ==========================================
    -- 3. ÁREA DE CONTENIDO (Derecha)
    -- ==========================================
    local cx = ui.barWidth + 20 -- Margen izquierdo
    local cw = ancho - ui.barWidth - 40 -- Ancho disponible
    local topY = 60 -- Donde empieza el contenido tras el título

    -- CABECERA COMÚN
    love.graphics.setFont(love.graphics.newFont(24))
    love.graphics.setColor(ui.accent)
    local titulos = {"JUGAR", "MEJORAS", "LOGROS", "RÉCORDS", "TIENDA", "AJUSTES"}
    love.graphics.print(titulos[menuTab], cx, 20)
    
    -- MONEDAS (Arriba a la derecha)
    love.graphics.setFont(love.graphics.newFont(16))
    love.graphics.setColor(1, 0.84, 0)
    love.graphics.printf("COINS: " .. datosGuardados.monedas, cx, 25, cw, "right")

    -------------------------------------------------
    -- TAB 1: JUGAR (Pantalla Principal)
    -------------------------------------------------
    if menuTab == 1 then
        -- 1. Definir posiciones base
        local cx = ui.barWidth + 20
        local cw = ancho - ui.barWidth - 40
        
        -- Definir dónde está la dificultad (Derecha) para no chocar
        local diffW = 160
        local diffX = ancho - diffW - 20 
        
        -- Definir geometría del BLOQUE CENTRAL (Nivel + Botón Jugar)
        -- Calculamos el espacio disponible entre la barra lateral y el menú de dificultad
        local espacioDisponible = diffX - cx 
        -- El ancho será máximo 340px, o menos si la pantalla es muy estrecha
        local blockW = math.min(340, espacioDisponible - 10) 
        -- Lo centramos en ese espacio disponible
        local blockX = cx + (espacioDisponible - blockW) / 2
        
        -- =================================================
        -- A. NAVE (SIEMPRE CENTRADA EN EL FONDO)
        -- =================================================
        -- Forzamos la posición al centro exacto de la pantalla
        local pX = ancho / 2
        local pY = alto / 2
        
        -- Dibujamos un círculo decorativo detrás muy sutil
        love.graphics.setColor(1,1,1,0.03) -- Muy transparente
        love.graphics.circle("line", pX, pY, 150)
        
        love.graphics.push()
        love.graphics.translate(pX, pY)
        
        -- Escala fija o ligeramente adaptativa, pero siempre visible
        -- Usamos una escala base de 4.0 para que se vea bien grande detrás
        local escalaNave = 4.0 
        
        love.graphics.scale(escalaNave, escalaNave)
        love.graphics.rotate(-1.57) -- Mirando arriba
        
        -- Dibujar la nave con un poco de transparencia si quieres que no moleste al texto
        -- O normal si quieres que destaque. Aquí la pongo normal:
        love.graphics.setColor(1, 1, 1, 0.8) -- 80% de opacidad para no pelear con los botones
        
        local skinTipo = "basica"
        for _, s in ipairs(skins) do 
            if s.id == datosGuardados.skinActual then skinTipo = s.tipo break end 
        end
        dibujarNaveVisual(skinTipo)
        love.graphics.pop()

        -- =================================================
        -- B. SELECTOR DE NIVEL (CENTRO - ALINEADO CON BOTÓN)
        -- =================================================
        local selY = alto - 180 
        local selH = 60

        -- Fondo del selector
        love.graphics.setColor(0, 0, 0, 0.5)
        love.graphics.rectangle("fill", blockX, selY, blockW, selH, 8)
        
        local nivelData = listaNiveles[nivelSeleccionado]
        local estaBloqueado = nivelSeleccionado > datosGuardados.nivelMaximoDesbloqueado

        -- Textos
        if estaBloqueado then
            love.graphics.setColor(0.5, 0.5, 0.5)
            love.graphics.setFont(fuentes.grande)
            love.graphics.printf("BLOQUEADO", blockX, selY + 15, blockW, "center")
            love.graphics.setFont(fuentes.peque)
            love.graphics.printf("Completa el anterior", blockX, selY + 40, blockW, "center")
        else
            love.graphics.setColor(nivelData.colores.part) 
            love.graphics.setFont(fuentes.grande)
            love.graphics.printf("NIVEL " .. nivelData.id, blockX, selY + 10, blockW, "center")
            love.graphics.setColor(0.8, 0.8, 0.8)
            love.graphics.setFont(fuentes.peque)
            local min = math.floor(nivelData.tiempoMeta / 60)
            love.graphics.printf(nivelData.nombre .. " (" .. min .. " min)", blockX, selY + 40, blockW, "center")
        end

        -- Flechas
        love.graphics.setFont(fuentes.titulo)
        love.graphics.setColor(1, 1, 1)
        if nivelSeleccionado > 1 then
            love.graphics.print("<", blockX - 30, selY + 10)
        end
        if nivelSeleccionado < #listaNiveles then
            if nivelSeleccionado >= datosGuardados.nivelMaximoDesbloqueado then love.graphics.setColor(0.5,0.5,0.5) end
            love.graphics.print(">", blockX + blockW + 10, selY + 10)
        end
        
        -- =================================================
        -- C. BOTÓN JUGAR (CENTRO - MISMO ANCHO)
        -- =================================================
        local btnY = alto - 80 -- Un poco más arriba
        local btnH = 60
        
        if estaBloqueado then
            love.graphics.setColor(0.3, 0.3, 0.3)
        else
            love.graphics.setColor(ui.accent2)
        end
        
        love.graphics.rectangle("fill", blockX, btnY, blockW, btnH, 10)
        love.graphics.setColor(0, 0.2, 0.1)
        love.graphics.setFont(love.graphics.newFont(26))
        love.graphics.printf("JUGAR", blockX, btnY + 15, blockW, "center")
        love.graphics.setFont(love.graphics.newFont(16))

        -- =================================================
        -- D. SELECTOR DE DIFICULTAD (DERECHA - FIJO)
        -- =================================================
        local diffStartY = 80
        
        love.graphics.setColor(ui.text)
        love.graphics.print("DIFICULTAD:", diffX, diffStartY - 25)
        
        local difs = {"FÁCIL", "NORMAL", "DIFÍCIL", "GOD"}
        for i, d in ipairs(difs) do
            local bY = diffStartY + (i-1)*50
            if dificultadSeleccionada == i then
                love.graphics.setColor(ui.accent)
                love.graphics.rectangle("fill", diffX, bY, diffW, 40, 4)
                love.graphics.setColor(0,0,0)
            else
                love.graphics.setColor(1,1,1,0.1)
                love.graphics.rectangle("fill", diffX, bY, diffW, 40, 4)
                love.graphics.setColor(ui.textDim)
            end
            love.graphics.printf(d, diffX, bY+10, diffW, "center")
        end
    

    -------------------------------------------------
    -- TAB 2: MEJORAS (OPTIMIZADO)
    -------------------------------------------------
    elseif menuTab == 2 then
        love.graphics.setScissor(cx, topY, cw, alto - topY - 10)
        local y = topY - scrollMejoras
        
        local listaMejoras = {
            {k="dano", n="Daño Base", cost=100, icon="⚔"},
            {k="xp", n="Ganancia XP", cost=150, icon="⭐"},
            {k="velocidad", n="Velocidad", cost=120, icon="⚡"},
            {k="vida", n="Vida Max", cost=200, icon="❤"},
            {k="regeneracion", n="Regeneración", cost=250, icon="+"},
            {k="critico", n="Crítico", cost=300, icon="★"}
        }

        for i, m in ipairs(listaMejoras) do
            -- OPTIMIZACIÓN: Solo dibujar si está visible en pantalla
            if y > topY - 100 and y < alto then
                local nivel = datosGuardados.mejoras[m.k] or 0
                local costo = m.cost * (nivel + 1)
                
                -- Fondo
                love.graphics.setColor(0,0,0,0.5)
                love.graphics.rectangle("fill", cx, y, cw, 80, 8)
                love.graphics.setColor(ui.accent[1], ui.accent[2], ui.accent[3], 0.3)
                love.graphics.rectangle("line", cx, y, cw, 80, 8)
                
                -- Texto
                love.graphics.setColor(ui.accent)
                love.graphics.setFont(fuentes.normal) -- USAR FUENTE PRECARGADA
                love.graphics.print(m.icon, cx + 15, y + 25)
                love.graphics.setColor(ui.text)
                love.graphics.print(m.n, cx + 40, y + 15)
                
                love.graphics.setFont(fuentes.peque) -- USAR FUENTE PRECARGADA
                love.graphics.print("Nv. " .. nivel .. " (Sig: " .. costo .. "$)", cx + 40, y + 45)
                love.graphics.setFont(fuentes.normal) -- Restaurar
                
                -- Botones
                local btnW = 90
                local btnX = cx + cw - btnW - 10
                
                if datosGuardados.monedas >= costo then
                    love.graphics.setColor(0,1,0,0.2); love.graphics.rectangle("fill", btnX, y+10, btnW, 60, 4)
                    love.graphics.setColor(0,1,0); love.graphics.rectangle("line", btnX, y+10, btnW, 60, 4)
                    love.graphics.setColor(1,1,1); love.graphics.printf("+", btnX, y+20, btnW, "center")
                else
                    love.graphics.setColor(0.3,0.3,0.3,0.5); love.graphics.rectangle("fill", btnX, y+10, btnW, 60, 4)
                    love.graphics.setColor(0.5,0.5,0.5); love.graphics.printf("X", btnX, y+20, btnW, "center")
                end
                
                if nivel > 0 then
                    local revX = btnX - 50
                    love.graphics.setColor(1,0,0,0.2); love.graphics.rectangle("fill", revX, y+10, 40, 60, 4)
                    love.graphics.setColor(1,0,0); love.graphics.rectangle("line", revX, y+10, 40, 60, 4)
                    love.graphics.printf("-", revX, y+20, 40, "center")
                end
            end
            y = y + 90
        end
        love.graphics.setScissor()

    -------------------------------------------------
    -- TAB 3: LOGROS (OPTIMIZADO)
    -------------------------------------------------
    elseif menuTab == 3 then
        love.graphics.setScissor(cx, topY, cw, alto - topY - 10)
        local y = topY - scrollLogros
        
        for i, logro in ipairs(logros) do
            -- OPTIMIZACIÓN: Solo dibujar si es visible
            if y > topY - 100 and y < alto then
                local unlocked = datosGuardados.logrosDesbloqueados[logro.id]
                
                if unlocked then love.graphics.setColor(0, 0.2, 0.1, 0.6) else love.graphics.setColor(0, 0, 0, 0.5) end
                love.graphics.rectangle("fill", cx, y, cw, 60, 6)
                
                if unlocked then love.graphics.setColor(0,1,0.5) else love.graphics.setColor(0.3,0.3,0.3) end
                love.graphics.rectangle("line", cx, y, cw, 60, 6)
                
                love.graphics.setColor(ui.text)
                love.graphics.setFont(fuentes.normal)
                love.graphics.print(unlocked and "[✔]" or "[  ]", cx + 15, y + 20)
                love.graphics.print(logro.nombre, cx + 50, y + 10)
                
                love.graphics.setFont(fuentes.peque) -- USAR FUENTE PRECARGADA
                love.graphics.setColor(ui.textDim)
                love.graphics.print(logro.desc, cx + 50, y + 35)
                love.graphics.setFont(fuentes.normal)
            end
            y = y + 70
        end
        love.graphics.setScissor()

    -------------------------------------------------
    -- TAB 4: RECORDS (Leaderboard)
    -------------------------------------------------
    elseif menuTab == 4 then
        love.graphics.setScissor(cx, topY, cw, alto - topY - 10)
        local y = topY - scrollRecords
        
        if #datosGuardados.leaderboard == 0 then
            love.graphics.setColor(ui.textDim)
            love.graphics.printf("¡Juega para registrar récords!", cx, y + 50, cw, "center")
        end

        for i, rec in ipairs(datosGuardados.leaderboard) do
            local colorBorde = {0.3, 0.3, 0.3}
            if i == 1 then colorBorde = {1, 0.8, 0} -- Oro
            elseif i == 2 then colorBorde = {0.8, 0.8, 0.8} -- Plata
            elseif i == 3 then colorBorde = {0.8, 0.5, 0.2} end -- Bronce
            
            love.graphics.setColor(0,0,0,0.5)
            love.graphics.rectangle("fill", cx, y, cw, 50, 4)
            love.graphics.setColor(colorBorde)
            love.graphics.rectangle("line", cx, y, cw, 50, 4)
            
            love.graphics.setColor(ui.text)
            love.graphics.print("#" .. i, cx + 15, y + 15)
            love.graphics.print("Nivel " .. (rec.nivel or "?"), cx + 60, y + 15)
            
            love.graphics.setColor(ui.accent)
            local t = rec.tiempo or 0
            love.graphics.printf(string.format("%02d:%02d", math.floor(t/60), t%60), cx, y + 15, cw - 20, "right")
            
            y = y + 60
        end
        love.graphics.setScissor()

    -------------------------------------------------
    -- TAB 5: TIENDA (OPTIMIZADO)
    -------------------------------------------------
    elseif menuTab == 5 then
        love.graphics.setScissor(cx, topY, cw, alto - topY - 10)
        local y = topY - scrollTienda
        
        love.graphics.setColor(ui.accent)
        love.graphics.print("ARMAS", cx, y)
        y = y + 30
        
        for _, arma in ipairs(armasCompra) do
            -- OPTIMIZACIÓN
            if y > topY - 100 and y < alto then
                local comprada = false
                for _, id in ipairs(datosGuardados.armasDesbloqueadas) do if id == arma.id then comprada = true break end end
                
                love.graphics.setColor(0,0,0,0.6)
                love.graphics.rectangle("fill", cx, y, cw, 60, 6)
                
                love.graphics.setColor(ui.text)
                love.graphics.print(arma.nombre, cx + 15, y + 10)
                
                love.graphics.setFont(fuentes.peque) -- USAR FUENTE PRECARGADA
                love.graphics.setColor(ui.textDim)
                love.graphics.print(arma.desc, cx + 15, y + 35)
                love.graphics.setFont(fuentes.normal)
                
                local btnW = 90
                local btnX = cx + cw - btnW - 10
                
                if comprada then
                    love.graphics.setColor(0,1,0)
                    love.graphics.printf("PROPIO", btnX, y + 20, btnW, "center")
                else
                    if datosGuardados.monedas >= arma.costo then
                        love.graphics.setColor(1,0.8,0,0.2); love.graphics.rectangle("fill", btnX, y+10, btnW, 40, 4)
                        love.graphics.setColor(1,0.8,0); love.graphics.rectangle("line", btnX, y+10, btnW, 40, 4)
                        love.graphics.setColor(1,1,1); love.graphics.printf(arma.costo.."$", btnX, y+12, btnW, "center")
                    else
                        love.graphics.setColor(0.5,0,0); love.graphics.printf(arma.costo.."$", btnX, y+20, btnW, "center")
                    end
                end
            end
            y = y + 70
        end
        
        y = y + 20
        -- === SKINS ===
        love.graphics.setColor(ui.accent)
        love.graphics.print("CLASES", cx, y)
        y = y + 30
        
        for _, skin in ipairs(skins) do
            -- 1. OPTIMIZACIÓN: Solo calcular y dibujar si es visible en pantalla
            if y > topY - 100 and y < alto then
                local desbloqueada = false
                for _, id in ipairs(datosGuardados.skinsDesbloqueadas) do if id == skin.id then desbloqueada = true break end end
                local equipada = (datosGuardados.skinActual == skin.id)
                
                love.graphics.setColor(0,0,0,0.6)
                love.graphics.rectangle("fill", cx, y, cw, 70, 6)
                
                -- Miniatura nave
                love.graphics.push()
                love.graphics.translate(cx + 30, y + 35)
                love.graphics.scale(1.2, 1.2); love.graphics.rotate(-1.57)
                if desbloqueada then dibujarNaveVisual(skin.tipo) else love.graphics.setColor(0.3,0.3,0.3); love.graphics.circle("fill",0,0,10) end
                love.graphics.pop()
                
                love.graphics.setColor(ui.text)
                love.graphics.print(skin.nombre, cx + 60, y + 15)
                
                -- 2. OPTIMIZACIÓN: Usar fuente precargada en lugar de crear una nueva
                love.graphics.setFont(fuentes.peque)
                love.graphics.setColor(ui.textDim)
                love.graphics.print(skin.desc, cx + 60, y + 40)
                love.graphics.setFont(fuentes.normal) -- Restaurar
                
                local btnW = 90
                local btnX = cx + cw - btnW - 10
                
                if desbloqueada then
                    if equipada then
                        love.graphics.setColor(0,1,0); love.graphics.printf("USANDO", btnX, y+25, btnW, "center")
                    else
                        love.graphics.setColor(0,1,1,0.2); love.graphics.rectangle("fill", btnX, y+15, btnW, 40, 4)
                        love.graphics.setColor(0,1,1); love.graphics.rectangle("line", btnX, y+15, btnW, 40, 4)
                        love.graphics.setColor(1,1,1); love.graphics.printf("EQUIPAR", btnX, y+25, btnW, "center")
                    end
                else
                    if datosGuardados.monedas >= skin.costo then
                        love.graphics.setColor(1,0.8,0,0.2); love.graphics.rectangle("fill", btnX, y+15, btnW, 40, 4)
                        love.graphics.setColor(1,0.8,0); love.graphics.rectangle("line", btnX, y+15, btnW, 40, 4)
                        love.graphics.setColor(1,1,1); love.graphics.printf(skin.costo.."$", btnX, y+25, btnW, "center")
                    else
                        love.graphics.setColor(0.5,0,0); love.graphics.printf(skin.costo.."$", btnX, y+35, btnW, "center")
                    end
                end
            end
            -- IMPORTANTE: Incrementar Y fuera del if para mantener la posición correcta
            y = y + 80
        end
        love.graphics.setScissor()

    -------------------------------------------------
    -- TAB 6: AJUSTES (Settings)
    -------------------------------------------------
    elseif menuTab == 6 then
        local y = topY + 20
        love.graphics.setColor(0,0,0,0.5)
        love.graphics.rectangle("fill", cx, y, cw, 100, 8)
        love.graphics.setColor(ui.accent)
        love.graphics.rectangle("line", cx, y, cw, 100, 8)
        
        love.graphics.setColor(ui.text)
        love.graphics.print("ZOOM CÁMARA: " .. string.format("%.1f", zoomJuego) .. "x", cx + 20, y + 20)
        
        local btnSize = 50
        local btnY = y + 45
        -- Menos
        love.graphics.setColor(1,0.5,0,0.2); love.graphics.rectangle("fill", cx+20, btnY, btnSize, 40, 4)
        love.graphics.setColor(1,0.5,0); love.graphics.rectangle("line", cx+20, btnY, btnSize, 40, 4)
        love.graphics.setColor(1,1,1); love.graphics.printf("-", cx+20, btnY+10, btnSize, "center")
        
        -- Más
        love.graphics.setColor(0,1,0.5,0.2); love.graphics.rectangle("fill", cx+90, btnY, btnSize, 40, 4)
        love.graphics.setColor(0,1,0.5); love.graphics.rectangle("line", cx+90, btnY, btnSize, 40, 4)
        love.graphics.setColor(1,1,1); love.graphics.printf("+", cx+90, btnY+10, btnSize, "center")
    end
end

-- =====================================================
-- NUEVA FUNCIÓN DE DIBUJADO PROCEDURAL DE ENEMIGOS
-- =====================================================
function dibujarEnemigoProcedural(e)
    local r = e.radio
    -- Usamos el tiempo para animaciones sutiles (rotación interna, pulsos)
    local t = tiempoJuego or 0 

    -- Obtenemos el color base del enemigo
    local cR, cG, cB = e.color[1], e.color[2], e.color[3]

    if e.tipo == 1 then
        -- TIPO 1: DRON CUADRADO BLINDADO (Reemplaza al cuadrado simple)
        
        -- 1. Armadura base (Más oscura que el color principal)
        love.graphics.setColor(cR * 0.5, cG * 0.5, cB * 0.5)
        love.graphics.rectangle("fill", -r, -r, r*2, r*2, 4) -- Esquinas redondeadas

        -- 2. Placas de armadura internas
        love.graphics.setColor(cR * 0.7, cG * 0.7, cB * 0.7)
        love.graphics.rectangle("fill", -r+4, -r+4, r*2-8, r*2-8, 2)

        -- 3. Núcleo de energía y propulsores (Modo Aditivo para brillo)
        love.graphics.setBlendMode("add")
        -- Núcleo central pulsante
        local pulse = 1 + math.sin(t * 10) * 0.1
        love.graphics.setColor(cR, cG, cB, 0.8)
        love.graphics.circle("fill", 0, 0, (r * 0.4) * pulse)
        
        -- Propulsores en las esquinas
        love.graphics.setColor(cR, cG, cB, 0.6)
        love.graphics.circle("fill", -r+2, -r+2, 3)
        love.graphics.circle("fill", r-2, -r+2, 3)
        love.graphics.circle("fill", -r+2, r-2, 3)
        love.graphics.circle("fill", r-2, r-2, 3)
        love.graphics.setBlendMode("alpha")

        -- 4. Borde de energía
        love.graphics.setLineWidth(2)
        love.graphics.setColor(cR, cG, cB, 0.5)
        love.graphics.rectangle("line", -r, -r, r*2, r*2, 4)


    elseif e.tipo == 2 then
        -- TIPO 2: ORBE VELOZ (Reemplaza al hexágono)
        
        -- 1. Cuerpo esférico principal
        love.graphics.setColor(cR * 0.6, cG * 0.6, cB * 0.6)
        love.graphics.circle("fill", 0, 0, r)

        -- 2. Anillo exterior giratorio (Indica velocidad)
        love.graphics.push()
        love.graphics.rotate(t * 5) -- Gira rápido
        love.graphics.setBlendMode("add")
        love.graphics.setColor(cR, cG, cB, 0.4)
        love.graphics.setLineWidth(3)
        -- Dibujamos un hexágono giratorio como "escudo" o motor
        love.graphics.circle("line", 0, 0, r + 2, 6) 
        love.graphics.setBlendMode("alpha")
        love.graphics.pop()

        -- 3. Núcleo brillante
        love.graphics.setBlendMode("add")
        love.graphics.setColor(1, 1, 1, 0.8)
        love.graphics.circle("fill", 0, 0, r * 0.5)
        love.graphics.setColor(cR, cG, cB, 0.9)
        love.graphics.circle("fill", 0, 0, r * 0.3)
        love.graphics.setBlendMode("alpha")


    elseif e.tipo == 3 then
        -- TIPO 3: TANQUE PESADO (Reemplaza al triángulo)
        
        -- 1. Chasis pesado (Muy oscuro)
        love.graphics.setColor(cR * 0.3, cG * 0.3, cB * 0.3)
        -- Polígono triangular más ancho y agresivo
        local vertices = {0, r,  r, -r*0.8,  -r, -r*0.8}
        love.graphics.polygon("fill", vertices)

        -- 2. Placas de blindaje superior
        love.graphics.setColor(cR * 0.5, cG * 0.5, cB * 0.5)
        love.graphics.polygon("fill", 0, r-5, r-5, -r*0.8+5, -r+5, -r*0.8+5)

        -- 3. "Ojo" o cabina amenazante (Brillo intenso)
        love.graphics.setBlendMode("add")
        love.graphics.setColor(1, 0, 0, 0.9) -- Siempre rojo intenso para el ojo
        love.graphics.rectangle("fill", -r*0.3, -r*0.4, r*0.6, 4)
        love.graphics.setBlendMode("alpha")

        -- 4. Borde blindado
        love.graphics.setLineWidth(3)
        love.graphics.setColor(cR*0.8, cG*0.8, cB*0.8)
        love.graphics.polygon("line", vertices)


    elseif e.tipo == 9 then
        -- TIPO 9: JEFE FINAL (Mothership)
        -- Un diseño mucho más complejo y grande

        -- 1. Anillo exterior de soporte (Gira lento)
        love.graphics.push()
        love.graphics.rotate(t * 0.5)
        love.graphics.setColor(cR*0.4, cG*0.4, cB*0.4)
        love.graphics.setLineWidth(8)
        love.graphics.circle("line", 0, 0, r)
        -- Pequeñas torretas en el anillo
        for i=0, 7 do
            local a = (math.pi*2/8)*i
            love.graphics.rectangle("fill", math.cos(a)*r - 5, math.sin(a)*r - 5, 10, 10)
        end
        love.graphics.pop()

        -- 2. Cuerpo central masivo
        love.graphics.setColor(cR*0.2, cG*0.2, cB*0.2)
        love.graphics.circle("fill", 0, 0, r * 0.7)

        -- 3. Gran Reactor Central Pulsante
        local pulse = 1 + math.sin(t * 3) * 0.2
        love.graphics.setBlendMode("add")
        -- Glow exterior grande
        love.graphics.setColor(cR, cG, cB, 0.3)
        love.graphics.circle("fill", 0, 0, r * 0.5 * pulse)
        -- Núcleo caliente
        love.graphics.setColor(1, 0.8, 0.5, 0.9)
        love.graphics.circle("fill", 0, 0, r * 0.3)
        love.graphics.setBlendMode("alpha")
        
        -- 4. Borde de energía
        love.graphics.setLineWidth(4)
        love.graphics.setColor(cR, cG, cB)
        love.graphics.circle("line", 0, 0, r * 0.7)

    else
        -- Fallback para tipos no definidos (círculo simple con glow)
        love.graphics.setColor(cR*0.5, cG*0.5, cB*0.5)
        love.graphics.circle("fill", 0, 0, r)
        love.graphics.setBlendMode("add")
        love.graphics.setColor(cR, cG, cB, 0.5)
        love.graphics.circle("line", 0, 0, r)
        love.graphics.setBlendMode("alpha")
    end
    
    -- Restaurar ancho de línea por seguridad
    love.graphics.setLineWidth(1)
end

-- Comprar/Equipar skins
function comprarSkin(id)
    -- Verificar si ya está desbloqueada
    for _, skinId in ipairs(datosGuardados.skinsDesbloqueadas) do
        if skinId == id then return false end
    end
    
    for _, skin in ipairs(skins) do
        if skin.id == id and datosGuardados.monedas >= skin.costo then
            table.insert(datosGuardados.skinsDesbloqueadas, id)
            datosGuardados.monedas = datosGuardados.monedas - skin.costo
            guardarDatos()
            if sonidos.coin then sonidos.coin:play() end
            return true
        end
    end
    return false
end

function equiparSkin(id)
    -- Verificar si está desbloqueada
    for _, skinId in ipairs(datosGuardados.skinsDesbloqueadas) do
        if skinId == id then
            datosGuardados.skinActual = id
            guardarDatos()
            return true
        end
    end
    return false
end

-- Lootbox
function abrirLootbox()
    if datosGuardados.monedas >= 400 and not lootboxAbriendo then
        -- Seleccionar skin random que no esté desbloqueada
        local skinsDisponibles = {}
        for _, skin in ipairs(skins) do
            if skin.id ~= "default" then
                local desbloqueada = false
                for _, id in ipairs(datosGuardados.skinsDesbloqueadas) do
                    if id == skin.id then desbloqueada = true break end
                end
                if not desbloqueada then
                    table.insert(skinsDisponibles, skin)
                end
            end
        end
        
        if #skinsDisponibles > 0 then
            lootboxAbriendo = true
            lootboxTimer = 0
            lootboxSkinGanada = skinsDisponibles[math.random(#skinsDisponibles)]
            
            -- Desbloquear y guardar inmediatamente
            datosGuardados.monedas = datosGuardados.monedas - 400
            table.insert(datosGuardados.skinsDesbloqueadas, lootboxSkinGanada.id)
            guardarDatos()
            
            if sonidos.coin then sonidos.coin:play() end
        else
            -- Si todas están desbloqueadas, mostrar mensaje
            lootboxAbriendo = true
            lootboxTimer = 0
            lootboxSkinGanada = nil
        end
    end
end

-- Comprar armas
function comprarArma(id)
    -- Verificar si ya está desbloqueada
    for _, armaId in ipairs(datosGuardados.armasDesbloqueadas) do
        if armaId == id then return false end
    end
    
    for _, arma in ipairs(armasCompra) do
        if arma.id == id and datosGuardados.monedas >= arma.costo then
            table.insert(datosGuardados.armasDesbloqueadas, id)
            datosGuardados.monedas = datosGuardados.monedas - arma.costo
            guardarDatos()
            if sonidos.coin then sonidos.coin:play() end
            return true
        end
    end
    return false
end

-- Comprar mejoras
function comprarMejora(idx)
    if estado == "menu" and menuTab == 2 then
        local mejoras = {
            {key="dano", costo=100, max=20},
            {key="xp", costo=150, max=20},
            {key="velocidad", costo=120, max=20},
            {key="vida", costo=200, max=20},
            {key="regeneracion", costo=250, max=15},
            {key="critico", costo=300, max=10},
        }
        
        if mejoras[idx] then
            local m = mejoras[idx]
            local nivel = datosGuardados.mejoras[m.key]
            local costo = m.costo * (nivel + 1)
            if nivel < m.max and datosGuardados.monedas >= costo then
                datosGuardados.mejoras[m.key] = nivel + 1
                datosGuardados.monedas = datosGuardados.monedas - costo
                guardarDatos()
                if sonidos.coin then sonidos.coin:play() end
            end
        end
    end
end

-- Revertir mejoras
function revertirMejora(idx)
    if estado == "menu" and menuTab == 2 then
        local mejoras = {
            {key="dano", costo=100},
            {key="xp", costo=150},
            {key="velocidad", costo=120},
            {key="vida", costo=200},
            {key="regeneracion", costo=250},
            {key="critico", costo=300},
        }
        
        if mejoras[idx] then
            local m = mejoras[idx]
            local nivel = datosGuardados.mejoras[m.key]
            if nivel > 0 then
                local devolucion = math.floor((m.costo * nivel) * 0.5)
                datosGuardados.mejoras[m.key] = nivel - 1
                datosGuardados.monedas = datosGuardados.monedas + devolucion
                guardarDatos()
                if sonidos.coin then sonidos.coin:play() end
            end
        end
    end
end


function dibujarNaveVisual(tipo)
    if tipo == "basica" then
        love.graphics.setBlendMode("add")
        love.graphics.setColor(0, 0.8, 1, 0.3)
        love.graphics.polygon("fill", 22, 0, -10, -14, -6, 0, -10, 14)
        love.graphics.setBlendMode("alpha")
        love.graphics.setColor(0, 0.5, 0.8)
        love.graphics.polygon("fill", 18, 0, -8, -6, -8, 6)
        love.graphics.setColor(0.5, 0.9, 1)
        love.graphics.rectangle("fill", -12, -4, 4, 8)
        love.graphics.setColor(1, 1, 1)
        love.graphics.circle("fill", 2, 0, 3)
    elseif tipo == "fuego" then
        love.graphics.setBlendMode("add")
        love.graphics.setColor(1, 0.2, 0, 0.4)
        love.graphics.polygon("fill", 25, -5, 10, -15, -5, -5)
        love.graphics.polygon("fill", 25, 5, 10, 15, -5, 5)
        love.graphics.setBlendMode("alpha")
        love.graphics.setColor(0.8, 0, 0)
        love.graphics.polygon("fill", 15, 0, -10, -8, -5, 0, -10, 8)
        love.graphics.setColor(1, 0.6, 0)
        love.graphics.polygon("fill", -10, -12, -15, -15, -5, -8)
        love.graphics.polygon("fill", -10, 12, -15, 15, -5, 8)
        love.graphics.setColor(1, 1, 0)
        love.graphics.circle("fill", 0, 0, 4)
    elseif tipo == "organica" then
        love.graphics.setColor(0.1, 0.6, 0.2)
        love.graphics.circle("fill", 0, 0, 16, 6)
        love.graphics.setColor(0, 0.4, 0.1)
        love.graphics.rectangle("fill", -10, -18, 20, 36, 5, 5)
        love.graphics.setColor(0.4, 1, 0.4)
        love.graphics.circle("line", 0, 0, 12, 6)
        love.graphics.rectangle("fill", -12, -6, 24, 12, 3)
        love.graphics.setColor(0, 1, 0)
        love.graphics.circle("fill", 5, 5, 3)
        love.graphics.circle("fill", 5, -5, 3)
    elseif tipo == "dorada" then
        love.graphics.setBlendMode("add")
        love.graphics.setColor(1, 0.84, 0, 0.3)
        love.graphics.circle("fill", 0, 0, 18)
        love.graphics.setBlendMode("alpha")
        love.graphics.setColor(0.8, 0.6, 0)
        love.graphics.polygon("fill", 25, 0, -10, -8, -5, 0, -10, 8)
        love.graphics.setColor(1, 0.9, 0.2)
        love.graphics.arc("fill", "pie", -5, 0, 15, 1.5, 4.7)
        love.graphics.setColor(1, 1, 1)
        love.graphics.circle("fill", 0, 0, 5)
    elseif tipo == "fantasma" then
        love.graphics.setBlendMode("add")
        love.graphics.setColor(0.6, 0, 1, 0.5)
        love.graphics.polygon("fill", 20, -5, -5, -15, -15, -5)
        love.graphics.polygon("fill", 20, 5, -5, 15, -15, 5)
        love.graphics.setColor(0.8, 0.5, 1, 0.8)
        love.graphics.circle("fill", 0, 0, 6)
        love.graphics.setBlendMode("alpha")
    elseif tipo == "arcoiris" then
        local time = tiempoJuego or 0
        local r = math.sin(time)*0.5+0.5
        local g = math.sin(time+2)*0.5+0.5
        local b = math.sin(time+4)*0.5+0.5
        love.graphics.setBlendMode("add")
        love.graphics.setColor(r, g, b, 0.6)
        love.graphics.push()
        love.graphics.rotate(time * 2)
        love.graphics.rectangle("fill", -12, -12, 24, 24)
        love.graphics.pop()
        love.graphics.push()
        love.graphics.rotate(-time * 2)
        love.graphics.rectangle("line", -16, -16, 32, 32)
        love.graphics.pop()
        love.graphics.setColor(1, 1, 1)
        love.graphics.circle("fill", 0, 0, 5)
        love.graphics.setBlendMode("alpha")
    end
end
