from __future__ import annotations

from pathlib import Path

from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.table import WD_ALIGN_VERTICAL, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Inches, Pt, RGBColor

try:
    from PIL import Image, ImageDraw, ImageFont
except Exception:  # pragma: no cover
    Image = None
    ImageDraw = None
    ImageFont = None


ROOT = Path(__file__).resolve().parents[1]
OUT_DIR = ROOT / "docs"
ASSET_DIR = OUT_DIR / "informe_assets"
DOCX_PATH = OUT_DIR / "Informe_ChambaYa_Multiplataforma_Flutter.docx"

BLUE = "2E74B5"
DARK_BLUE = "1F4D78"
INK = "17313A"
MUTED = "60737A"
LIGHT = "F3FBFD"
BORDER = "D7EEF5"
WHITE = "FFFFFF"
ACCENT = "14A6D9"


def set_cell_shading(cell, fill: str) -> None:
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = tc_pr.find(qn("w:shd"))
    if shd is None:
        shd = OxmlElement("w:shd")
        tc_pr.append(shd)
    shd.set(qn("w:fill"), fill)


def set_cell_border(cell, color: str = BORDER, size: str = "8") -> None:
    tc = cell._tc
    tc_pr = tc.get_or_add_tcPr()
    borders = tc_pr.first_child_found_in("w:tcBorders")
    if borders is None:
        borders = OxmlElement("w:tcBorders")
        tc_pr.append(borders)
    for edge in ("top", "left", "bottom", "right"):
        tag = "w:" + edge
        element = borders.find(qn(tag))
        if element is None:
            element = OxmlElement(tag)
            borders.append(element)
        element.set(qn("w:val"), "single")
        element.set(qn("w:sz"), size)
        element.set(qn("w:space"), "0")
        element.set(qn("w:color"), color)


def set_cell_margins(cell, top=100, start=120, bottom=100, end=120) -> None:
    tc_pr = cell._tc.get_or_add_tcPr()
    tc_mar = tc_pr.first_child_found_in("w:tcMar")
    if tc_mar is None:
        tc_mar = OxmlElement("w:tcMar")
        tc_pr.append(tc_mar)
    for m, v in {"top": top, "start": start, "bottom": bottom, "end": end}.items():
        node = tc_mar.find(qn(f"w:{m}"))
        if node is None:
            node = OxmlElement(f"w:{m}")
            tc_mar.append(node)
        node.set(qn("w:w"), str(v))
        node.set(qn("w:type"), "dxa")


def set_table_width(table, widths) -> None:
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    table.autofit = False
    for row in table.rows:
        for idx, width in enumerate(widths):
            row.cells[idx].width = width


def style_run(run, bold=False, color=INK, size=11) -> None:
    run.font.name = "Calibri"
    run._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
    run._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
    run.font.size = Pt(size)
    run.font.bold = bold
    run.font.color.rgb = RGBColor.from_string(color)


def add_paragraph(doc, text="", style=None, bold_start: str | None = None):
    p = doc.add_paragraph(style=style)
    if bold_start and text.startswith(bold_start):
        r1 = p.add_run(bold_start)
        style_run(r1, bold=True)
        r2 = p.add_run(text[len(bold_start):])
        style_run(r2)
    else:
        run = p.add_run(text)
        style_run(run)
    return p


def add_bullet(doc, text: str, level: int = 0) -> None:
    p = doc.add_paragraph(style="List Bullet" if level == 0 else "List Bullet 2")
    run = p.add_run(text)
    style_run(run)


def add_number(doc, text: str) -> None:
    p = doc.add_paragraph(style="List Number")
    run = p.add_run(text)
    style_run(run)


def add_note_box(doc, text: str) -> None:
    table = doc.add_table(rows=1, cols=1)
    set_table_width(table, [Inches(6.25)])
    cell = table.cell(0, 0)
    set_cell_shading(cell, LIGHT)
    set_cell_border(cell, ACCENT, "10")
    set_cell_margins(cell, 140, 180, 140, 180)
    p = cell.paragraphs[0]
    p.paragraph_format.space_after = Pt(0)
    r = p.add_run(text)
    style_run(r, bold=True, color=INK, size=10.5)
    doc.add_paragraph()


def add_placeholder(doc, caption: str) -> None:
    table = doc.add_table(rows=1, cols=1)
    set_table_width(table, [Inches(6.25)])
    cell = table.cell(0, 0)
    set_cell_shading(cell, "F7FBFD")
    set_cell_border(cell, BORDER, "8")
    set_cell_margins(cell, 220, 220, 220, 220)
    p = cell.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r = p.add_run("Nota: " + caption)
    style_run(r, bold=True, color=MUTED, size=10.5)
    doc.add_paragraph()


def add_simple_table(doc, headers, rows, widths) -> None:
    table = doc.add_table(rows=1, cols=len(headers))
    set_table_width(table, widths)
    hdr = table.rows[0].cells
    for i, h in enumerate(headers):
        set_cell_shading(hdr[i], "E8EEF5")
        set_cell_border(hdr[i])
        set_cell_margins(hdr[i])
        hdr[i].vertical_alignment = WD_ALIGN_VERTICAL.CENTER
        p = hdr[i].paragraphs[0]
        r = p.add_run(h)
        style_run(r, bold=True, color=INK, size=10)
    for row_data in rows:
        cells = table.add_row().cells
        for i, value in enumerate(row_data):
            set_cell_border(cells[i])
            set_cell_margins(cells[i])
            cells[i].vertical_alignment = WD_ALIGN_VERTICAL.CENTER
            p = cells[i].paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            r = p.add_run(value)
            style_run(r, color=INK, size=9.5)
    doc.add_paragraph()


def draw_diagram(filename: str, title: str, boxes: list[str], arrows=True) -> Path:
    ASSET_DIR.mkdir(exist_ok=True)
    path = ASSET_DIR / filename
    if Image is None:
        return path
    w, h = 1500, 720
    img = Image.new("RGB", (w, h), "white")
    draw = ImageDraw.Draw(img)
    font_title = ImageFont.truetype("arial.ttf", 42) if Path("C:/Windows/Fonts/arial.ttf").exists() else None
    font_box = ImageFont.truetype("arial.ttf", 30) if Path("C:/Windows/Fonts/arial.ttf").exists() else None
    draw.rectangle([0, 0, w - 1, h - 1], outline="#D7EEF5", width=4)
    draw.text((55, 35), title, fill="#17313A", font=font_title)
    count = len(boxes)
    margin_x = 80
    gap = 45
    box_w = (w - 2 * margin_x - gap * (count - 1)) // count
    box_h = 220
    y = 245
    for i, label in enumerate(boxes):
        x = margin_x + i * (box_w + gap)
        draw.rounded_rectangle([x, y, x + box_w, y + box_h], radius=22, fill="#F3FBFD", outline="#14A6D9", width=4)
        lines = wrap_text(label, 18)
        total_h = len(lines) * 38
        ty = y + (box_h - total_h) / 2
        for line in lines:
            bbox = draw.textbbox((0, 0), line, font=font_box)
            draw.text((x + (box_w - (bbox[2] - bbox[0])) / 2, ty), line, fill="#17313A", font=font_box)
            ty += 38
        if arrows and i < count - 1:
            ax1 = x + box_w + 8
            ax2 = x + box_w + gap - 8
            ay = y + box_h // 2
            draw.line([ax1, ay, ax2, ay], fill="#60737A", width=5)
            draw.polygon([(ax2, ay), (ax2 - 22, ay - 13), (ax2 - 22, ay + 13)], fill="#60737A")
    img.save(path, quality=95)
    return path


def wrap_text(text: str, max_len: int) -> list[str]:
    words = text.split()
    lines: list[str] = []
    current: list[str] = []
    for word in words:
        if sum(len(w) for w in current) + len(current) + len(word) > max_len and current:
            lines.append(" ".join(current))
            current = [word]
        else:
            current.append(word)
    if current:
        lines.append(" ".join(current))
    return lines


def add_diagram(doc, path: Path, caption: str) -> None:
    if path.exists():
        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.add_run().add_picture(str(path), width=Inches(6.3))
        cap = doc.add_paragraph()
        cap.alignment = WD_ALIGN_PARAGRAPH.CENTER
        r = cap.add_run(caption)
        style_run(r, color=MUTED, size=9.5)
    else:
        add_placeholder(doc, caption)


def setup_styles(doc: Document) -> None:
    sec = doc.sections[0]
    sec.page_width = Inches(8.5)
    sec.page_height = Inches(11)
    sec.top_margin = Inches(1)
    sec.bottom_margin = Inches(1)
    sec.left_margin = Inches(1)
    sec.right_margin = Inches(1)
    sec.header_distance = Inches(0.492)
    sec.footer_distance = Inches(0.492)

    styles = doc.styles
    normal = styles["Normal"]
    normal.font.name = "Calibri"
    normal._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
    normal._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
    normal.font.size = Pt(11)
    normal.paragraph_format.space_after = Pt(6)
    normal.paragraph_format.line_spacing = 1.1

    for name, size, color, before, after in [
        ("Heading 1", 16, BLUE, 16, 8),
        ("Heading 2", 13, BLUE, 12, 6),
        ("Heading 3", 12, DARK_BLUE, 8, 4),
    ]:
        style = styles[name]
        style.font.name = "Calibri"
        style._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
        style._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
        style.font.size = Pt(size)
        style.font.bold = True
        style.font.color.rgb = RGBColor.from_string(color)
        style.paragraph_format.space_before = Pt(before)
        style.paragraph_format.space_after = Pt(after)
        style.paragraph_format.line_spacing = 1.1

    for list_style in ("List Bullet", "List Bullet 2", "List Number"):
        style = styles[list_style]
        style.font.name = "Calibri"
        style.font.size = Pt(11)
        style.paragraph_format.space_after = Pt(4)
        style.paragraph_format.line_spacing = 1.167


def add_footer(doc: Document) -> None:
    footer = doc.sections[0].footer
    p = footer.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.RIGHT
    r = p.add_run("ChambaYa - Informe Flutter")
    style_run(r, color=MUTED, size=9)


def build_doc() -> None:
    OUT_DIR.mkdir(exist_ok=True)
    doc = Document()
    setup_styles(doc)
    add_footer(doc)

    logo = ROOT / "app_chambaya" / "assets" / "logo.png"
    if logo.exists():
        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.add_run().add_picture(str(logo), width=Inches(1.1))

    title = doc.add_paragraph()
    title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r = title.add_run("INFORME DE PROYECTO FINAL")
    style_run(r, bold=True, color=BLUE, size=20)

    subtitle = doc.add_paragraph()
    subtitle.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r = subtitle.add_run("Aplicaciones Moviles Multiplataforma - Flutter")
    style_run(r, bold=True, color=INK, size=14)

    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r = p.add_run("Proyecto: ChambaYa")
    style_run(r, bold=True, color=INK, size=13)

    meta = doc.add_table(rows=4, cols=2)
    set_table_width(meta, [Inches(2.0), Inches(4.0)])
    rows = [
        ("Curso", "Aplicaciones Moviles Multiplataforma"),
        ("Tecnologia principal", "Flutter con Dart"),
        ("Tipo de aplicacion", "Bolsa de servicios locales para clientes y proveedores"),
        ("Entrega", "Semana 16"),
    ]
    for i, (k, v) in enumerate(rows):
        for j, text in enumerate((k, v)):
            cell = meta.rows[i].cells[j]
            set_cell_border(cell)
            set_cell_margins(cell)
            if j == 0:
                set_cell_shading(cell, "E8EEF5")
            run = cell.paragraphs[0].add_run(text)
            style_run(run, bold=(j == 0), color=INK, size=10.5)

    doc.add_page_break()

    doc.add_heading("Indice", level=1)
    for item in [
        "1. Introduccion y planteamiento del problema",
        "2. Solucion propuesta",
        "3. Actores y roles en la aplicacion movil",
        "4. Arquitectura Flutter del proyecto",
        "5. Consumo de API desde Flutter",
        "6. Gestion de sesion, seguridad y autenticacion",
        "7. Funcionalidades moviles implementadas",
        "8. Diagramas del funcionamiento",
        "9. Evidencias visuales sugeridas",
        "10. Pruebas, conclusiones y recomendaciones",
    ]:
        add_paragraph(doc, item)

    doc.add_heading("1. Introduccion y planteamiento del problema", level=1)
    add_paragraph(
        doc,
        "En muchas zonas urbanas, las personas necesitan contratar servicios de confianza para trabajos rapidos o especializados, como reparaciones, instalaciones, mantenimiento, limpieza o apoyo tecnico. El problema aparece cuando el cliente no tiene una forma clara de comparar proveedores, comunicarse de manera ordenada, revisar perfiles o dar seguimiento al servicio solicitado desde el celular.",
    )
    add_paragraph(
        doc,
        "ChambaYa responde a ese dolor mediante una aplicacion movil desarrollada en Flutter. El objetivo del informe es explicar la parte multiplataforma del proyecto, especialmente la estructura de pantallas, el consumo de API, la gestion de sesion, la carga de imagenes, las notificaciones, la mensajeria en tiempo real y el uso de camara para verificacion. El backend se menciona solo como servicio que entrega datos a la app.",
    )

    doc.add_heading("2. Solucion propuesta", level=1)
    add_paragraph(
        doc,
        "La solucion propuesta es una aplicacion movil llamada ChambaYa, orientada a conectar clientes que publican trabajos con proveedores que ofrecen servicios. La app permite registrarse, iniciar sesion, consultar trabajos, publicar solicitudes, buscar proveedores, conversar por mensajes, recibir notificaciones, editar perfil y acceder a procesos de verificacion para aumentar la confianza.",
    )
    add_bullet(doc, "Interfaz movil construida con Flutter y Material 3.")
    add_bullet(doc, "Consumo de una API REST para autenticacion, catalogos, perfiles, publicaciones, postulaciones, reportes y verificaciones.")
    add_bullet(doc, "Mensajeria y avisos en tiempo real mediante Socket.IO.")
    add_bullet(doc, "Carga de imagenes desde camara o galeria usando peticiones multipart.")
    add_bullet(doc, "Validacion de rostro y sonrisa con camara y ML Kit antes de enviar la evidencia de verificacion.")

    doc.add_heading("3. Actores y roles en la aplicacion movil", level=1)
    add_simple_table(
        doc,
        ["Actor", "Uso dentro de Flutter"],
        [
            ("Cliente", "Publica trabajos, revisa postulaciones, conversa con proveedores y califica el servicio."),
            ("Proveedor", "Completa su perfil, crea publicaciones de servicio, postula a trabajos y gestiona tratos."),
            ("Administrador", "Accede a una vista administrativa para revisar verificaciones, reportes y estados generales."),
            ("Visitante registrado", "Inicia sesion, completa datos basicos y navega por catalogos antes de usar funciones avanzadas."),
        ],
        [Inches(1.6), Inches(4.7)],
    )

    doc.add_heading("4. Arquitectura Flutter del proyecto", level=1)
    add_paragraph(
        doc,
        "El proyecto movil se encuentra en la carpeta app_chambaya. La estructura separa configuracion, red, sesion, servicios en tiempo real, modelos, utilidades compartidas y pantallas por funcionalidad. Esta division facilita que cada modulo de la app consuma la API sin repetir logica de token, rutas o decodificacion de respuestas.",
    )
    add_simple_table(
        doc,
        ["Carpeta o archivo", "Responsabilidad"],
        [
            ("lib/main.dart", "Inicializa servicios, tema visual, sesion y decide si mostrar login o la pantalla principal."),
            ("core/config/app_config.dart", "Define la URL base de la API segun plataforma o variable de compilacion."),
            ("core/network/api_client.dart", "Centraliza GET, POST, PATCH, DELETE, subida de archivos, token Bearer y reintento por 401."),
            ("core/session", "Guarda, recupera y limpia la sesion usando SharedPreferences."),
            ("core/realtime", "Conecta la app a eventos Socket.IO para notificaciones, mensajes y escritura en chat."),
            ("features", "Agrupa pantallas de autenticacion, trabajos, proveedores, mensajes, perfil, reportes y administracion."),
        ],
        [Inches(2.0), Inches(4.3)],
    )
    add_placeholder(doc, "colocar captura de la estructura del proyecto Flutter en el explorador de archivos o en el IDE.")

    doc.add_heading("5. Consumo de API desde Flutter", level=1)
    add_paragraph(
        doc,
        "La app consume la API mediante la clase ApiClient. Esta clase recibe una URL base y expone metodos para enviar solicitudes HTTP. Las pantallas no construyen manualmente toda la peticion, sino que llaman a metodos como api.get, api.post, api.patch, api.delete o api.uploadBytes. Con esto se evita duplicar cabeceras, codificacion JSON, tiempo de espera y manejo de errores.",
    )
    add_paragraph(
        doc,
        "La URL base se define en app_config.dart. En Android se usa una direccion de red local para que el dispositivo o emulador pueda comunicarse con el servidor, mientras que en otras plataformas se usa localhost. Tambien existe la opcion de compilar con API_BASE_URL para cambiar el destino sin modificar el codigo fuente.",
    )
    add_simple_table(
        doc,
        ["Operacion", "Ejemplo en la app", "Finalidad"],
        [
            ("GET", "/work-posts, /users/me, /notifications", "Consultar listas, perfiles y datos de pantalla."),
            ("POST", "/auth/login, /work-posts, /deals", "Crear sesiones, publicaciones, tratos o acciones nuevas."),
            ("PATCH", "/users/me, /applications/:id/status", "Actualizar estados, perfil o datos existentes."),
            ("DELETE", "/work-posts/:id, /messages/:id", "Eliminar recursos creados por el usuario."),
            ("UPLOAD", "/uploads/profile, /uploads/work-posts", "Enviar imagenes desde camara o galeria con multipart/form-data."),
        ],
        [Inches(1.0), Inches(2.25), Inches(3.05)],
    )
    add_note_box(
        doc,
        "Nota tecnica: el backend no se desarrolla como tema central del informe. Se considera como la API que responde a la aplicacion Flutter y permite demostrar comunicacion cliente-servidor."
    )

    doc.add_heading("6. Gestion de sesion, seguridad y autenticacion", level=1)
    add_paragraph(
        doc,
        "La autenticacion se maneja desde Flutter con login, registro y proveedores externos. Cuando el usuario inicia sesion, la app guarda accessToken, refreshToken y datos del usuario. El accessToken se envia en la cabecera Authorization con el formato Bearer para las rutas protegidas.",
    )
    add_paragraph(
        doc,
        "La sesion se conserva usando SharedPreferences. Al abrir la app, SessionManager intenta recuperar la sesion guardada y refrescar el token. Si el servidor responde con 401 en una ruta protegida, ApiClient ejecuta un refresco controlado, actualiza el token y repite la solicitud. Las rutas publicas de autenticacion no disparan refresco para evitar bucles de error.",
    )
    add_simple_table(
        doc,
        ["Elemento", "Uso en Flutter"],
        [
            ("Access token", "Permite consumir endpoints protegidos mientras la sesion esta activa."),
            ("Refresh token", "Permite solicitar un nuevo access token sin pedir login nuevamente."),
            ("SharedPreferences", "Mantiene la sesion entre cierres de la aplicacion."),
            ("Google y Facebook", "Permiten autenticacion social y luego envian el token recibido a la API."),
            ("Timeouts", "Evitan que la app quede cargando indefinidamente si la red falla."),
        ],
        [Inches(1.6), Inches(4.7)],
    )

    doc.add_heading("7. Funcionalidades moviles implementadas", level=1)
    doc.add_heading("7.1 Navegacion principal", level=2)
    add_paragraph(
        doc,
        "La pantalla principal usa un contenedor MainShell con barra inferior. Desde alli el usuario cambia entre Trabajos, Proveedores, Mensajes, Avisos y Perfil. El boton flotante permite publicar un nuevo trabajo desde la seccion principal.",
    )
    add_placeholder(doc, "colocar captura de la pantalla Home o Trabajos con la barra inferior visible.")

    doc.add_heading("7.2 Trabajos y proveedores", level=2)
    add_paragraph(
        doc,
        "Las pantallas de trabajos y proveedores consumen catalogos de distritos y profesiones para filtrar informacion. Los usuarios pueden crear publicaciones, revisar detalles, iniciar conversaciones, postular a trabajos y abrir perfiles publicos desde la app.",
    )
    add_placeholder(doc, "colocar captura de la lista de trabajos y otra captura del detalle de un trabajo.")
    add_placeholder(doc, "colocar captura de la pantalla de proveedores o del detalle de un proveedor.")

    doc.add_heading("7.3 Mensajeria, tratos y reseñas", level=2)
    add_paragraph(
        doc,
        "La mensajeria combina consumo de API REST para cargar conversaciones y Socket.IO para recibir nuevos mensajes o eventos de escritura en tiempo real. Tambien se integran acciones de tratos, aceptacion, finalizacion y reseñas para cerrar el ciclo del servicio desde el celular.",
    )
    add_placeholder(doc, "colocar captura del chat con mensajes y, si es posible, una imagen adjunta enviada.")

    doc.add_heading("7.4 Perfil y carga de imagenes", level=2)
    add_paragraph(
        doc,
        "El perfil permite completar datos como distrito, descripcion, oficio principal, oficios secundarios y foto. Para imagenes, la app usa ImagePicker y luego ApiClient.uploadBytes, que arma una solicitud multipart con el archivo y el token de autorizacion.",
    )
    add_placeholder(doc, "colocar captura del perfil del usuario y otra de editar perfil con foto.")

    doc.add_heading("7.5 Verificacion con camara", level=2)
    add_paragraph(
        doc,
        "El flujo de verificacion premium usa la camara frontal y google_mlkit_face_detection. Primero detecta que exista un rostro, luego solicita una sonrisa y recien despues permite continuar con la captura o carga del DNI. La informacion enviada incluye el numero de DNI, el resultado de vida, la probabilidad de sonrisa y las imagenes de evidencia para revision administrativa.",
    )
    add_placeholder(doc, "colocar captura de la pantalla que detecta el rostro.")
    add_placeholder(doc, "colocar captura de la indicacion de sonreir y del resultado aprobado.")
    add_placeholder(doc, "colocar captura del formulario donde se ingresa el DNI y se adjunta la foto del documento.")

    doc.add_heading("8. Diagramas del funcionamiento", level=1)
    d1 = draw_diagram(
        "diagrama_arquitectura.png",
        "Arquitectura movil de ChambaYa",
        ["Pantallas Flutter", "ApiClient", "API REST", "Datos y archivos"],
    )
    add_diagram(doc, d1, "Figura 1. Relacion general entre la app Flutter y la API.")
    d2 = draw_diagram(
        "diagrama_sesion.png",
        "Flujo de autenticacion y sesion",
        ["Login o registro", "Guardar sesion", "Enviar Bearer token", "Refrescar si vence"],
    )
    add_diagram(doc, d2, "Figura 2. Manejo de sesion desde Flutter.")
    d3 = draw_diagram(
        "diagrama_verificacion.png",
        "Verificacion premium con camara",
        ["Detectar rostro", "Confirmar sonrisa", "Capturar DNI", "Enviar evidencias"],
    )
    add_diagram(doc, d3, "Figura 3. Flujo movil de verificacion antes de revision administrativa.")

    doc.add_heading("9. Evidencias visuales sugeridas", level=1)
    add_paragraph(
        doc,
        "Las siguientes capturas pueden colocarse en los espacios marcados del informe. Es recomendable que las imagenes se tomen desde el emulador o dispositivo con datos reales de prueba para que la exposicion sea mas clara.",
    )
    for text in [
        "Nota: poner imagen de la pantalla de inicio de sesion o registro.",
        "Nota: poner imagen de la pantalla Home o Trabajos.",
        "Nota: poner imagen de publicar trabajo con formulario completo.",
        "Nota: poner imagen de lista de proveedores.",
        "Nota: poner imagen de chat en tiempo real.",
        "Nota: poner imagen de perfil y edicion de perfil.",
        "Nota: poner imagen de verificacion facial.",
        "Nota: poner imagen de DNI adjunto en verificacion.",
        "Nota: poner imagen de notificaciones o avisos.",
        "Nota: poner imagen del panel administrador si el usuario tiene rol admin.",
    ]:
        add_bullet(doc, text)

    doc.add_heading("10. Pruebas, conclusiones y recomendaciones", level=1)
    doc.add_heading("10.1 Pruebas realizadas desde el enfoque movil", level=2)
    add_bullet(doc, "Validar que la app abre y decide correctamente entre login y pantalla principal segun la sesion guardada.")
    add_bullet(doc, "Probar consumo de endpoints GET, POST, PATCH y DELETE desde pantallas reales.")
    add_bullet(doc, "Probar carga de imagenes desde galeria o camara en perfil, publicaciones, mensajes y reportes.")
    add_bullet(doc, "Probar recepcion de mensajes y notificaciones en tiempo real con dos usuarios.")
    add_bullet(doc, "Probar el flujo de verificacion facial siguiendo el orden rostro, sonrisa y DNI.")

    doc.add_heading("10.2 Conclusiones", level=2)
    for conclusion in [
        "Flutter permitio construir una aplicacion movil organizada por modulos, con una interfaz consistente y con navegacion fluida entre las funciones principales de ChambaYa.",
        "El consumo de API se centralizo en ApiClient, lo que facilita mantener cabeceras, tokens, conversion JSON, tiempos de espera y subida de imagenes sin repetir codigo en cada pantalla.",
        "La gestion de sesion con SharedPreferences y refresh token mejora la experiencia del usuario porque evita pedir login cada vez que abre la aplicacion.",
        "El uso de Socket.IO y notificaciones locales aporta una experiencia mas cercana a una app real, especialmente en mensajes, avisos y cambios de estado.",
        "La integracion de camara y ML Kit fortalece el enfoque multiplataforma del proyecto porque demuestra uso de capacidades nativas del dispositivo desde Flutter.",
    ]:
        add_number(doc, conclusion)

    doc.add_heading("10.3 Recomendaciones", level=2)
    add_bullet(doc, "Reemplazar los marcadores de nota por capturas reales antes de entregar el informe final.")
    add_bullet(doc, "Verificar la IP local de la API antes de probar en Android fisico o emulador.")
    add_bullet(doc, "Probar la app con al menos dos cuentas para demostrar chat, postulaciones y notificaciones.")
    add_bullet(doc, "Mantener el backend como soporte tecnico en la exposicion, pero explicar principalmente la implementacion Flutter.")

    doc.core_properties.title = "Informe ChambaYa Multiplataforma Flutter"
    doc.core_properties.subject = "Proyecto Final de Aplicaciones Moviles Multiplataforma"
    doc.core_properties.author = "ChambaYa"
    doc.save(DOCX_PATH)


if __name__ == "__main__":
    build_doc()
    print(DOCX_PATH)
