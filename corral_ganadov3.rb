# ============================================================
#  CORRAL PARA GANADO - Script Ruby para SketchUp 2025
#  Dimensiones: 20m x 15m
#  Incluye: cerco perimetral, puerta de entrada, bebedero,
#           comedero, manga de manejo y sombreadero
# ============================================================
#  INSTRUCCIONES DE USO:
#  1. Abrir SketchUp 2025
#  2. Ir a: Ventana > Consola Ruby (Window > Ruby Console)
#  3. Pegar todo este código y presionar Enter
#  O bien: Extensiones > Ejecutar script > seleccionar este archivo
# ============================================================

model = Sketchup.active_model
entities = model.active_entities
model.start_operation("Corral para Ganado", true)

# ----------------------------------------------------------
# PARÁMETROS GENERALES (en metros, SketchUp usa pulgadas)
# ----------------------------------------------------------
def m(val)
  val.m  # convierte metros a unidades SketchUp
end

# Dimensiones del corral principal
LARGO = 20.0   # metros
ANCHO = 15.0   # metros

# Postes y cerco
ALTO_CERCO     = 1.5    # metros
DIAMETRO_POSTE = 0.12   # metros
ESPACIADO_POST = 2.0    # metros entre postes
VIGAS          = 3      # número de vigas horizontales por vano

# Colores / materiales
mats = model.materials
mat_madera = mats.add("Madera_Corral")
mat_madera.color = Sketchup::Color.new(139, 90, 43)

mat_tierra = mats.add("Tierra_Corral")
mat_tierra.color = Sketchup::Color.new(180, 140, 100)

mat_concreto = mats.add("Concreto")
mat_concreto.color = Sketchup::Color.new(200, 200, 195)

mat_agua = mats.add("Agua")
mat_agua.color = Sketchup::Color.new(100, 180, 220)
mat_agua.alpha = 0.7

mat_techo = mats.add("Lamina_Techo")
mat_techo.color = Sketchup::Color.new(160, 160, 160)

# ----------------------------------------------------------
# FUNCIÓN: Crear poste cilíndrico (simplificado como caja)
# z_base: altura desde donde arranca el poste (por encima del suelo)
# ----------------------------------------------------------
Z_SUELO = 0.05  # los postes arrancan 5cm sobre el nivel 0 (encima del suelo)

def crear_poste(entities, x, y, alto, diametro, material, z_base = Z_SUELO)

  d2 = diametro / 2.0

  pts = [
    Geom::Point3d.new(m(x - d2), m(y - d2), m(z_base)),
    Geom::Point3d.new(m(x + d2), m(y - d2), m(z_base)),
    Geom::Point3d.new(m(x + d2), m(y + d2), m(z_base)),
    Geom::Point3d.new(m(x - d2), m(y + d2), m(z_base))
  ]

  face = entities.add_face(pts)

  # evitar error si SketchUp eliminó la cara
  return unless face && face.valid?

  face.pushpull(m(alto))

  if face.valid?
    face.material = material
    face.back_material = material
  end

end

# ----------------------------------------------------------
# FUNCIÓN: Crear viga horizontal (tabla del cerco)
# ----------------------------------------------------------
def crear_viga(entities, x1, y1, x2, y2, z, grosor_v, grosor_h, material)

  dx = x2 - x1
  dy = y2 - y1
  len = Math.sqrt(dx*dx + dy*dy)
  return if len < 0.01

  nx = dx / len
  ny = dy / len

  px = -ny * grosor_v / 2.0
  py =  nx * grosor_v / 2.0

  pts = [
    Geom::Point3d.new(m(x1 + px), m(y1 + py), m(z)),
    Geom::Point3d.new(m(x2 + px), m(y2 + py), m(z)),
    Geom::Point3d.new(m(x2 - px), m(y2 - py), m(z)),
    Geom::Point3d.new(m(x1 - px), m(y1 - py), m(z))
  ]

  face = entities.add_face(pts)
  return unless face && face.valid?

  face.pushpull(m(grosor_h))

  if face.valid?
    face.material = material
    face.back_material = material
  end

end

# ----------------------------------------------------------
# 1. SUELO DEL CORRAL (plataforma de tierra compactada)
# ----------------------------------------------------------
suelo_pts = [
  Geom::Point3d.new(0,       0,       m(0.05)),
  Geom::Point3d.new(m(LARGO), 0,       m(0.05)),
  Geom::Point3d.new(m(LARGO), m(ANCHO), m(0.05)),
  Geom::Point3d.new(0,       m(ANCHO), m(0.05))
]
suelo = entities.add_face(suelo_pts)
suelo.pushpull(m(-0.20))   # baja 20cm, superficie queda en z=0.05
suelo.material = mat_tierra
suelo.back_material = mat_tierra

# ----------------------------------------------------------
# 2. CERCO PERIMETRAL
#    Postes cada 2m + 3 vigas horizontales
# ----------------------------------------------------------

# Lados del corral: [x_inicio, y_inicio, x_fin, y_fin]
lados = [
  [0, 0, LARGO, 0],          # Sur
  [LARGO, 0, LARGO, ANCHO],  # Este
  [LARGO, ANCHO, 0, ANCHO],  # Norte
  [0, ANCHO, 0, 0]           # Oeste
]

lados.each do |x1, y1, x2, y2|
  dx = x2 - x1
  dy = y2 - y1
  len = Math.sqrt(dx*dx + dy*dy)
  n_postes = (len / ESPACIADO_POST).floor + 1

  (0..n_postes).each do |i|
    t = [i.to_f / n_postes, 1.0].min
    px = x1 + dx * t
    py = y1 + dy * t
    crear_poste(entities, px, py, ALTO_CERCO, DIAMETRO_POSTE, mat_madera)
  end

  # Vigas horizontales (tablas del cerco)
  (1..VIGAS).each do |v|
    z_viga = ALTO_CERCO * v.to_f / (VIGAS + 1)
    crear_viga(entities, x1, y1, x2, y2, z_viga, 0.05, 0.12, mat_madera)
  end
end

# ----------------------------------------------------------
# 3. PUERTA DE ENTRADA (lado Sur, centrada, 3m de ancho)
#    Se deja un vano y se agregan postes reforzados
# ----------------------------------------------------------
puerta_x  = (LARGO - 3.0) / 2.0
puerta_w  = 3.0
puerta_h  = ALTO_CERCO

# Postes de la puerta (más gruesos)
[puerta_x, puerta_x + puerta_w].each do |px|
  crear_poste(entities, px, 0, puerta_h + 0.3, 0.18, mat_madera)
end

# Hoja de la puerta (posición abierta, girada ~90°)
# Se dibuja como un panel plano al costado
[0, 1, 2].each do |i|
  z_p = puerta_h * (i + 1).to_f / 4.0
  crear_viga(entities, puerta_x, 0, puerta_x, -1.4, z_p, 0.05, 0.10, mat_madera)
end
# Larguero vertical de la hoja
crear_poste(entities, puerta_x, -1.4, puerta_h, 0.08, mat_madera)

# ----------------------------------------------------------
# 4. BEBEDERO (esquina NE, 2m x 0.6m x 0.5m)
# ----------------------------------------------------------
beb_x = LARGO - 2.5
beb_y = ANCHO - 1.5
beb_largo = 2.0
beb_ancho = 0.6
beb_alto  = 0.5
beb_grosor = 0.08

# Base exterior
beb_pts = [
  Geom::Point3d.new(m(beb_x),            m(beb_y),            0),
  Geom::Point3d.new(m(beb_x + beb_largo), m(beb_y),            0),
  Geom::Point3d.new(m(beb_x + beb_largo), m(beb_y + beb_ancho), 0),
  Geom::Point3d.new(m(beb_x),            m(beb_y + beb_ancho), 0)
]
beb_face = entities.add_face(beb_pts)
beb_face.pushpull(m(beb_alto))
beb_face.material = mat_concreto
beb_face.back_material = mat_concreto

# Interior (agua)
agua_pts = [
  Geom::Point3d.new(m(beb_x + beb_grosor),            m(beb_y + beb_grosor),            m(beb_grosor)),
  Geom::Point3d.new(m(beb_x + beb_largo - beb_grosor), m(beb_y + beb_grosor),            m(beb_grosor)),
  Geom::Point3d.new(m(beb_x + beb_largo - beb_grosor), m(beb_y + beb_ancho - beb_grosor), m(beb_grosor)),
  Geom::Point3d.new(m(beb_x + beb_grosor),            m(beb_y + beb_ancho - beb_grosor), m(beb_grosor))
]
agua_face = entities.add_face(agua_pts)
agua_face.pushpull(m(beb_alto - beb_grosor - 0.05))
agua_face.material = mat_agua
agua_face.back_material = mat_agua

# ----------------------------------------------------------
# 5. COMEDERO (lado Norte, 3m x 0.5m x 0.7m)
# ----------------------------------------------------------
com_x = 1.0
com_y = ANCHO - 0.8
com_largo = 4.0
com_ancho = 0.5
com_alto  = 0.7

com_pts = [
  Geom::Point3d.new(m(com_x),            m(com_y),            0),
  Geom::Point3d.new(m(com_x + com_largo), m(com_y),            0),
  Geom::Point3d.new(m(com_x + com_largo), m(com_y + com_ancho), 0),
  Geom::Point3d.new(m(com_x),            m(com_y + com_ancho), 0)
]
com_face = entities.add_face(com_pts)
com_face.pushpull(m(com_alto))
com_face.material = mat_madera
com_face.back_material = mat_madera

# ----------------------------------------------------------
# 6. DIVISIÓN CENTRAL DEL CORRAL
# ----------------------------------------------------------

div_x = LARGO / 2.0

# postes de la división
n_postes = (ANCHO / ESPACIADO_POST).floor + 1

(0..n_postes).each do |i|
  y = ANCHO * i.to_f / n_postes
  crear_poste(entities, div_x, y, ALTO_CERCO, DIAMETRO_POSTE, mat_madera)
end

# vigas de la división
(1..VIGAS).each do |v|
  z = ALTO_CERCO * v.to_f / (VIGAS + 1)
  crear_viga(entities, div_x, 0, div_x, ANCHO, z, 0.05, 0.12, mat_madera)
end



# ----------------------------------------------------------
# 6. MANGA DE MANEJO (dentro del corral)
# dimensiones reales: 6m largo x 1m ancho
# ----------------------------------------------------------

manga_x = 2.0                  # separada del cerco oeste
manga_y = ANCHO / 2.0 - 0.5    # centrada
manga_largo = 6.0
manga_ancho = 1.0

# dos lados de la manga
lados_manga = [
  [manga_x, manga_y, manga_x + manga_largo, manga_y],
  [manga_x, manga_y + manga_ancho, manga_x + manga_largo, manga_y + manga_ancho]
]

lados_manga.each do |x1, y1, x2, y2|

  dx = x2 - x1
  dy = y2 - y1
  len = Math.sqrt(dx*dx + dy*dy)

  n_postes = (len / ESPACIADO_POST).floor + 1

  # crear postes
  (0..n_postes).each do |i|
    t = i.to_f / n_postes
    px = x1 + dx * t
    py = y1 + dy * t
    crear_poste(entities, px, py, ALTO_CERCO + 0.3, DIAMETRO_POSTE, mat_madera)
  end

  # vigas horizontales
  (1..VIGAS).each do |v|
    z_viga = (ALTO_CERCO + 0.3) * v.to_f / (VIGAS + 1)
    crear_viga(entities, x1, y1, x2, y2, z_viga, 0.04, 0.12, mat_madera)
  end

end

# ----------------------------------------------------------
# 7. SOMBREADERO (centro del corral, estructura simple)
#    6m x 4m con 4 postes y techo inclinado de lámina
# ----------------------------------------------------------
som_x  = LARGO/2.0 - 3.0
som_y  = ANCHO/2.0 - 2.0
som_w  = 6.0
som_d  = 4.0
som_h1 = 3.0   # altura lado bajo
som_h2 = 3.8   # altura lado alto

# 4 postes del sombreadero
[[som_x, som_y, som_h1],
 [som_x + som_w, som_y, som_h1],
 [som_x + som_w, som_y + som_d, som_h2],
 [som_x, som_y + som_d, som_h2]].each do |px, py, ph|
  crear_poste(entities, px, py, ph, 0.15, mat_madera)
end

# Techo inclinado (una cara plana)
techo_pts = [
  Geom::Point3d.new(m(som_x),        m(som_y),        m(som_h1)),
  Geom::Point3d.new(m(som_x + som_w), m(som_y),        m(som_h1)),
  Geom::Point3d.new(m(som_x + som_w), m(som_y + som_d), m(som_h2)),
  Geom::Point3d.new(m(som_x),        m(som_y + som_d), m(som_h2))
]
techo = entities.add_face(techo_pts)
techo.pushpull(m(0.05))
techo.material = mat_lamina rescue nil
techo.material = mat_concreto

# ----------------------------------------------------------
# 8. AJUSTAR VISTA Y FINALIZAR
# ----------------------------------------------------------
model.commit_operation

# Centrar vista en el modelo
view = model.active_view
view.zoom_extents

UI.messagebox(
  "✅ CORRAL PARA GANADO creado exitosamente!\n\n" \
  "📐 Dimensiones: #{LARGO}m x #{ANCHO}m\n\n" \
  "Incluye:\n" \
  "  • Cerco perimetral con postes y vigas\n" \
  "  • Puerta de entrada (3m) con hoja abatible\n" \
  "  • Bebedero de concreto (2m) con agua\n" \
  "  • Comedero de madera (4m)\n" \
  "  • Manga de manejo lateral (6m)\n" \
  "  • Sombreadero central con techo inclinado\n\n" \
  "Tip: Usa 'Zoom Extents' (Ctrl+Shift+E) si no ves el modelo."
)

# ----------------------------------------------------------
# ETIQUETAS 3D - Se agregan después del commit como operación nueva
# ----------------------------------------------------------
model.start_operation("Etiquetas Corral", true)
ents = model.active_entities

def etiquetar(ents, texto, ox, oy, oz, tx, ty, tz)
  ents.add_text(
    texto,
    Geom::Point3d.new(ox, oy, oz),
    Geom::Vector3d.new(tx - ox, ty - oy, tz - oz)
  )
end

def m2(v); v.m; end

# 1. Corral principal
etiquetar(ents, "CORRAL PRINCIPAL\n20m x 15m",
  m2(10.0), m2(7.5), m2(0.1),
  m2(10.0), m2(7.5), m2(4.0))

# 2. Cerco perimetral
etiquetar(ents, "CERCO PERIMETRAL\nPostes c/2m - 3 vigas",
  m2(10.0), m2(0.0), m2(1.5),
  m2(10.0), m2(-3.0), m2(2.5))

# 3. Puerta de entrada
etiquetar(ents, "PUERTA DE ENTRADA\n3m de ancho",
  m2(10.0), m2(0.0), m2(1.8),
  m2(10.0), m2(-4.5), m2(3.0))

# 4. Bebedero
etiquetar(ents, "BEBEDERO\n2m x 0.6m - Concreto",
  m2(18.5), m2(13.8), m2(0.5),
  m2(22.0), m2(16.0), m2(2.0))

# 5. Comedero
etiquetar(ents, "COMEDERO\n4m x 0.5m - Madera",
  m2(3.0), m2(14.2), m2(0.7),
  m2(3.0), m2(18.0), m2(2.0))

# 6. Manga de manejo
etiquetar(ents, "MANGA DE MANEJO\n6m x 1m",
  m2(3.2), m2(7.5), m2(1.8),
  m2(-1.5), m2(7.5), m2(3.0))

# 7. Sombreadero
etiquetar(ents, "SOMBREADERO\n6m x 4m - Techo inclinado",
  m2(10.0), m2(9.5), m2(3.8),
  m2(14.0), m2(13.0), m2(5.0))

model.commit_operation
Sketchup.active_model.active_view.zoom_extents
UI.messagebox("✅ Etiquetas agregadas correctamente a todos los componentes.")