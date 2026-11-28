# Werkzeug-sprache.py: baut Sprache/Englisch.lua.
#
#     python3 Werkzeug-sprache.py        (aus der Wurzel des Quellbaums)
#
# HIER STEHT DIE UEBERSETZUNG -- Sprache/Englisch.lua ist erzeugt. Wer
# einen englischen Text aendert oder einen neuen deutschen uebersetzt,
# tut es in dieser Datei und laesst sie laufen.
#
# Jeder Eintrag: E("Deutsch, wie es GEZEIGT wird", "English"). Der
# deutsche Text muss Zeichen fuer Zeichen stimmen -- am sichersten
# kopiert man ihn aus der Meldung von Pruefung/sprache_dry.lua.
#
# Texte, die der Code ZUSAMMENSETZT (eine Zahl, ein Name mittendrin),
# stehen unten als MUSTER.
#
# Was fehlt, sagt Pruefung/sprache_dry.lua: sie oeffnet auf einem
# englischen Client jede Seite und meldet jeden Text, der deutsch
# geblieben ist.
import sys

T = {}
fehler = []
# WEITERE SPRACHEN (0.141.0): Franzoesisch, Spanisch, Russisch. Ihr
# Grundbestand steht je Sprache in Werkzeug-sprache-<xx>.json
# ({deutsch: uebersetzt}), ihre Muster in Werkzeug-sprache-<xx>.muster
# (Lua, der Rumpf von L.Muster). Ein NEUER Text bekommt seine
# Uebersetzungen gleich hier mit:
#     E("Deutsch", "English", fr="...", es="...", ru="...")
# Was hier steht, gilt vor der JSON-Datei. Fehlt einem Text eine
# Sprache, bricht der Lauf ab -- sonst stuende er dort englisch.
WEITERE = [("fr", "Franzoesisch", "Französisch"),
           ("es", "Spanisch", "Spanisch"),
           ("ru", "Russisch", "Russisch")]
MEHR = {kurz: {} for kurz, _, _ in WEITERE}

def E(de, en, **mehr):
    T[de] = en
    for kurz, text in mehr.items():
        MEHR[kurz][de] = text

# ---------------------------------------------------------------- Seiten
E("Gruppe", "Group")
E("Unitframes", "Unit Frames")
E("Unitframe", "Unit Frame")
E("Profile", "Profiles")
E("Klickzauber", "Click Casting")
E("Vererbung", "Inheritance")
E("Bearbeitungsmodus", "Edit Mode")
E("Designer", "Designer")
E("Reichweite", "Range")
E("Wie viele Unitframes nebeneinander stehen, wie weit sie auseinander liegen, und ob das Ziel jedes Mitglieds dazukommt.", "How many unit frames sit side by side, how far apart they are, and whether each member's target is added.")
E("Welche Unitframes Sana zeigt, und ob Blizzards eigene dabei verschwinden.", "Which unit frames Sana shows, and whether Blizzard's own disappear.")
E("Einstellungssätze und Klickbelegungen -- je Charakter einer, und der Weg nach draußen.", "Settings profiles and click bindings -- one per character, plus import and export.")
E("Welcher Klick auf ein Unitframe was tut -- je Unitframe getrennt.", "What each click on a unit frame does -- separately for each unit frame.")
E("Welche Bereiche dieses Unitframe von einem anderen uebernimmt -- lebendig, nicht abgeschrieben.", "Which areas this unit frame takes from another one -- live, not copied.")
E("Unitframes mit der Maus an ihren Platz ziehen, und wie groß sie alle sind.", "Drag unit frames into place with the mouse, and set how big they all are.")
E("Jedes Unitframe hat sein eigenes Template. Links die Indikatoren, rechts deren Eigenschaften; in der schwebenden Vorschau lässt sich jeder mit der Maus an seinen Platz ziehen. Oben in der Liste liegt vorn -- \"Runter\" schiebt einen Indikator hinter die anderen, etwa die Gesundheitsleiste.", "Every unit frame has its own template. Indicators on the left, their properties on the right; in the floating preview each one can be dragged into place. The top of the list is in front -- \"Down\" moves an indicator behind the others, such as the health bar.")
E("Abblenden, was außerhalb der eigenen Reichweite ist.", "Fade whatever is out of your own range.")

# ---------------------------------------------------------------- Rahmennamen
E("Spieler", "Player")
E("Ziel", "Target")
E("Ziel des Ziels", "Target of Target")
E("Fokus", "Focus")
E("Begleiter", "Pet")
E("Ziel des Mitglieds", "Member's Target")
E("Schlachtzug", "Raid")
E("Tank", "Tank")
E("Heiler", "Healer")
E("Schaden", "Damage")

# ---------------------------------------------------------------- Gruppe
E("Anordnung", "Layout")
E("Senkrecht anordnen", "Arrange Vertically")
E("Unitframes je Block", "Unit Frames per Block")
E("Abstand waagerecht", "Horizontal Spacing")
E("Abstand senkrecht", "Vertical Spacing")
E("Nach Rollen sortieren", "Sort by Role")
E("Reihenfolge", "Order")
E("Linksziehen: Reihenfolge ändern", "Left-drag: change order")
E("Ziel jedes Mitglieds zeigen", "Show Each Member's Target")
E("Gruppe zur Probe", "Test Group")
E("aus", "off")
E("Aus", "Off")
E("Tote", "Dead")
E("Bei senkrechter Anordnung ist ein Block eine Spalte: 5 heißt eine Spalte je Gruppe. Die Maße eines einzelnen Unitframes gehören zum Template und stehen auf der Seite \"Designer\".", "With a vertical layout a block is a column: 5 means one column per group. The size of a single unit frame belongs to the template and is set on the \"Designer\" page.")
E("Versatz waagerecht", "Horizontal Offset")
E("Versatz senkrecht", "Vertical Offset")
E("links daneben", "to the left")
E("rechts daneben", "to the right")
E("darueber", "above")
E("darunter", "below")
E("|cffff4040Die Gruppe ist nicht geladen.|r", "|cffff4040The group is not loaded.|r")

# ---------------------------------------------------------------- Unitframes
E("Einzelne Unitframes", "Single Unit Frames")
E("Blizzards Unitframe aus", "Hide Blizzard's Unit Frame")
E("Das Ziel des Mitglieds steht auf der Seite \"Gruppe\". Blizzards Unitframes gehen über einen Zustandstreiber weg, nicht per Hide -- im Kampf holt Sana es nach.", "The member's target is on the \"Group\" page. Blizzard's unit frames are hidden through a state driver, not Hide -- in combat Sana catches up afterwards.")
E("|cffff4040Die Einzelrahmen sind auf diesem Stand nicht zu haben.|r", "|cffff4040Single unit frames are not available in this state.|r")
E("Knopf an der Minimap", "Minimap Button")
E("Knopf an der Minimap zeigen", "Show Minimap Button")
E("Linksklick öffnet und schließt dieses Fenster, Rechtsklick gibt die Unitframes frei. Mit der Maus lässt sich der Knopf am Kartenrand entlang ziehen.", "Left-click opens and closes this window, right-click unlocks the unit frames. The button can be dragged along the edge of the map.")
E("Links: Einstellungen auf und zu", "Left: open and close settings")
E("Rechts: Schnellschalter", "Right: Quick Toggles", fr="Clic droit : bascules rapides", es="Clic derecho: conmutadores rápidos", ru="ПКМ: быстрые переключатели")
E("Ziehen: am Kartenrand entlang", "Drag: along the edge of the map")

# ---------------------------------------------------------------- Profile
E("Einstellungen", "Settings")
E("Klickbelegungen", "Click Bindings")
E("Preset", "Preset")
E("Preset laden", "Load Preset")
E("Profil wählen", "Choose Profile")
E("Aktiv", "Active")
E("Neu", "New")
E("Name", "Name")
E("Kopie des aktiven", "Copy of Active")
E("Löschen", "Delete")
E("Export und Import", "Export and Import")
E("Aktionsliste", "Action Log", fr="Journal d’actions", es="Registro de acciones", ru="Журнал действий")
E("Eigene Zauber mitlesen", "Follow Your Own Spells",
  fr="Suivre vos propres sorts", es="Seguir tus propios hechizos", ru="Следить за своими заклинаниями")
E("Aktionsliste anzeigen", "Show Action Log",
  fr="Afficher le journal d’actions", es="Mostrar el registro de acciones", ru="Показывать журнал действий")
E("Zeilen der Aktionsliste", "Action Log Rows",
  fr="Lignes du journal d’actions", es="Filas del registro de acciones", ru="Строки журнала действий")
E("Größe der Aktionsliste", "Action Log Size",
  fr="Taille du journal d’actions", es="Tamaño del registro de acciones", ru="Размер журнала действий")
E("Aktionsliste leeren", "Clear Action Log",
  fr="Vider le journal d’actions", es="Vaciar el registro de acciones", ru="Очистить журнал действий")
E("Das mitgelieferte Preset ist auf dem Stand vom 18.11.2026 -- mit eigenen Templates für Schlachtzug, Tanks, Begleiter und Boss.",
  "The bundled preset is now as of 2026-11-18 -- with its own templates for raid, tanks, pets and boss.",
  fr="Le préréglage fourni date désormais du 18/11/2026 -- avec ses propres modèles pour le raid, les tanks, les familiers et le boss.",
  es="El preset incluido es ahora el del 18/11/2026 -- con plantillas propias para banda, tanques, mascotas y jefe.",
  ru="Встроенный пресет обновлён до состояния на 18.11.2026 -- со своими шаблонами для рейда, танков, питомцев и босса.")
E("Das 3D-Porträt kann bei Tod oder offline schwarzweiß werden: zwei Haken am Indikator im Designer. Bei einem vorhandenen 3D-Porträt bitte einmal setzen.",
  "The 3D portrait can turn black and white when dead or offline: two checkboxes on the indicator in the Designer. For an existing 3D portrait, please tick them once.",
  fr="Le portrait 3D peut passer en noir et blanc en cas de mort ou de déconnexion\xa0: deux cases sur l’indicateur dans le Concepteur. Pour un portrait 3D existant, cochez-les une fois.",
  es="El retrato 3D puede ponerse en blanco y negro al morir o estar desconectado: dos casillas en el indicador del Diseñador. En un retrato 3D ya existente, márcalas una vez.",
  ru="3D-портрет может становиться чёрно-белым при смерти или выходе из сети: два флажка у индикатора в Конструкторе. У уже существующего 3D-портрета поставьте их один раз.")
E("Der Bufftracker wählt den Rang jetzt nach der Stufe des Ziels, wie die Klickzauber -- derselbe Schalter auf der Klickseite gilt für beide.",
  "The buff tracker now picks the rank by the target's level, like click casting -- the same switch on the \"Click Casting\" page applies to both.",
  fr="Le suivi des améliorations choisit désormais le rang selon le niveau de la cible, comme les sorts au clic -- le même réglage de la page des sorts au clic vaut pour les deux.",
  es="El rastreador de beneficios elige ahora el rango según el nivel del objetivo, igual que los hechizos por clic -- el mismo interruptor de la página de clics vale para ambos.",
  ru="Трекер баффов теперь выбирает ранг по уровню цели, как и заклинания по клику -- один и тот же переключатель на странице кликов действует для обоих.")
E("Raster dunkel", "Dark Grid", fr="Grille sombre", es="Cuadrícula oscura", ru="Тёмная сетка")
E("Zeichnet das Raster schwarz statt weiß -- für helle Klassenfarben, auf denen die weißen Linien verschwinden.",
  "Draws the grid in black instead of white -- for light class colors on which the white lines disappear.",
  fr="Dessine la grille en noir au lieu de blanc -- pour les couleurs de classe claires sur lesquelles les lignes blanches disparaissent.",
  es="Dibuja la cuadrícula en negro en lugar de blanco -- para colores de clase claros en los que las líneas blancas desaparecen.",
  ru="Рисует сетку чёрной вместо белой -- для светлых цветов классов, на которых белые линии не видны.")
E("Das Raster im Designer läuft jetzt über das ganze Templatefenster, und mit „Raster dunkel“ zeichnet es schwarz statt weiß.",
  'The grid in the Designer now covers the whole template window, and "Dark Grid" draws it in black instead of white.',
  fr="La grille du Concepteur couvre désormais toute la fenêtre du modèle, et «\xa0Grille sombre\xa0» la dessine en noir au lieu de blanc.",
  es="La cuadrícula del Diseñador cubre ahora toda la ventana de la plantilla, y \"Cuadrícula oscura\" la dibuja en negro en lugar de blanco.",
  ru="Сетка в Конструкторе теперь покрывает всё окно шаблона, а «Тёмная сетка» рисует её чёрной вместо белой.")
E("Vorschau", "Preview", fr="Aperçu", es="Vista previa", ru="Предпросмотр")
E("Vorschau der Bosse", "Boss Preview", fr="Aperçu des boss", es="Vista previa de jefes", ru="Предпросмотр боссов")
E("Zeigt alle fünf Bossplätze mit dem eigenen Charakter und dem Reiter „Bosse“, zum Einrichten und Verschieben. Wird nicht gespeichert und endet mit Kampfbeginn.",
  'Shows all five boss slots with your own character and the "Bosses" tab, for setup and moving. It is not saved and ends when combat starts.',
  fr="Affiche les cinq emplacements de boss avec votre personnage et l’onglet «\xa0Boss\xa0», pour les régler et les déplacer. N’est pas enregistré et prend fin au début du combat.",
  es="Muestra los cinco huecos de jefe con tu propio personaje y la pestaña \"Jefes\", para configurarlos y moverlos. No se guarda y termina al empezar el combate.",
  ru="Показывает все пять мест боссов с вашим персонажем и вкладкой «Боссы» для настройки и перемещения. Не сохраняется и заканчивается с началом боя.")
E("Die Bossplätze stehen nicht mehr in der Gruppenvorschau. Sie haben eine eigene: „Vorschau der Bosse“ auf der Lasche „Bosse“, mit Reiter.",
  'The boss slots are no longer part of the group preview. They have their own: "Boss Preview" on the "Bosses" tab, with a title tab.',
  fr="Les emplacements de boss ne font plus partie de l’aperçu du groupe. Ils ont le leur\xa0: «\xa0Aperçu des boss\xa0» dans l’onglet «\xa0Boss\xa0», avec un onglet de titre.",
  es="Los huecos de jefe ya no forman parte de la vista previa del grupo. Tienen la suya: \"Vista previa de jefes\" en la pestaña \"Jefes\", con pestaña de título.",
  ru="Места боссов больше не входят в предпросмотр группы. У них свой: «Предпросмотр боссов» на вкладке «Боссы», с ярлыком-заголовком.")
E("„Buff auch von anderen zeigen“ wirkt jetzt nur bei Charakteren, die den Buff selbst wirken können. Das mitgelieferte Preset trägt keine Bufflisten mehr.",
  '"Also Show a Buff from Others" now only takes effect on characters who can cast the buff themselves. The bundled preset no longer carries buff lists.',
  fr="«\xa0Afficher aussi celle des autres\xa0» ne s’applique désormais qu’aux personnages qui peuvent lancer eux-mêmes l’amélioration. Le préréglage fourni ne contient plus de listes d’améliorations.",
  es="\"Mostrar beneficio también de otros\" solo actúa ahora en personajes que pueden lanzar ellos mismos el beneficio. El preset incluido ya no contiene listas de beneficios.",
  ru="«Показывать бафф и от других» теперь действует только у персонажей, которые сами могут наложить этот бафф. Встроенный пресет больше не содержит списков баффов.")
E("Übernommen", "Charmed", fr="Charmé", es="Hechizado", ru="Под контролем")
E("Übernommen (Rand)", "Charmed (Border)", fr="Charmé (bordure)", es="Hechizado (borde)", ru="Под контролем (кайма)")
E("Kontrollverlust", "Loss of Control", fr="Perte de contrôle", es="Pérdida de control", ru="Потеря контроля")
E("Kontrollverlust-Symbol", "Loss of Control Icon", fr="Icône de perte de contrôle", es="Icono de pérdida de control", ru="Значок потери контроля")
E("Kontrollverlust (Rand)", "Loss of Control (Border)", fr="Perte de contrôle (bordure)", es="Pérdida de control (borde)", ru="Потеря контроля (кайма)")
E("Betäubt", "Stunned", fr="Étourdi", es="Aturdido", ru="Оглушён")
E("Übernommen (Fläche)", "Charmed (Fill)", fr="Charmé (surface)", es="Hechizado (relleno)", ru="Под контролем (заливка)")
E("Totgestellt", "Feigning", fr="Feint la mort", es="Finge muerte", ru="Притворяется")
E("Neu im Katalog: „Übernommen“ als Rand oder Fläche -- markiert bezauberte Mitspieler lila, die Farbe ist frei wählbar. Der Statustext zeigt „Totgestellt“ statt „Tot“.",
  'New in the catalog: "Charmed" as a border or fill -- marks mind-controlled group members in purple, with a color of your choice. The status text shows "Feigning" instead of "Dead".',
  fr="Nouveau dans le catalogue\xa0: «\xa0Charmé\xa0» en bordure ou en surface -- marque en violet les membres du groupe sous contrôle mental, la couleur est libre. Le texte d’état affiche «\xa0Feint la mort\xa0» au lieu de «\xa0Mort\xa0».",
  es="Nuevo en el catálogo: \"Hechizado\" como borde o relleno -- marca en morado a los miembros del grupo bajo control mental, con el color que elijas. El texto de estado muestra \"Finge muerte\" en lugar de \"Muerto\".",
  ru="Новое в каталоге: «Под контролем» каймой или заливкой -- помечает фиолетовым участников группы под контролем разума, цвет можно выбрать свой. Текст состояния показывает «Притворяется» вместо «Мертв».")
E("Bedrohung in Prozent", "Threat in Percent", fr="Menace en pourcentage", es="Amenaza en porcentaje", ru="Угроза в процентах")
E("Bedrohung (Prozent)", "Threat (Percent)", fr="Menace (pourcentage)", es="Amenaza (porcentaje)", ru="Угроза (проценты)")
E("Neu im Katalog: „Bedrohung (Prozent)“ -- die Bedrohung als Zahl, an Gruppenframes gegen dein Ziel, an Ziel und Boss deine eigene.",
  'New in the catalog: "Threat (Percent)" -- threat as a number, on group frames against your target, on target and boss frames your own.',
  fr="Nouveau dans le catalogue\xa0: «\xa0Menace (pourcentage)\xa0» -- la menace sous forme de nombre, sur les cadres de groupe contre votre cible, sur la cible et les boss la vôtre.",
  es="Nuevo en el catálogo: \"Amenaza (porcentaje)\" -- la amenaza como número, en los marcos de grupo contra tu objetivo, en objetivo y jefes la tuya.",
  ru="Новое в каталоге: «Угроза (проценты)» -- угроза числом: на рамках группы против вашей цели, на цели и боссах ваша собственная.")
E("Nur ich selbst", "Only Myself", fr="Moi uniquement", es="Solo yo", ru="Только я")
E("Bufftracker: je Buff lässt sich „Nur ich selbst“ wählen -- für Buffs wie Inneres Feuer, die nur auf den eigenen Charakter gehen.",
  'Buff Tracker: "Only Myself" can be chosen per buff -- for buffs like Inner Fire that can only be cast on your own character.',
  fr="Suivi des améliorations\xa0: «\xa0Moi uniquement\xa0» se choisit par amélioration -- pour celles comme Feu intérieur, qui ne se lancent que sur son propre personnage.",
  es="Rastreador de beneficios: se puede elegir \"Solo yo\" por beneficio -- para beneficios como Fuego interno, que solo se lanzan sobre tu propio personaje.",
  ru="Отслеживание баффов: для каждого баффа можно выбрать «Только я» -- для таких, как Внутренний огонь, которые накладываются только на своего персонажа.")
E("Stopp", "Stop", fr="Stop", es="Parar", ru="Стоп")
E("Bricht vor diesem Zauber ab, was du gerade wirkst (/stopcasting) -- etwa das Schießen mit dem Zauberstab. Auch ein eigener laufender Zauber wird dabei abgebrochen.",
  "Cancels whatever you are casting before this spell (/stopcasting) -- for example shooting with a wand. A spell of your own that is still being cast is cancelled as well.",
  fr="Interrompt ce que vous lancez avant ce sort (/stopcasting) -- par exemple le tir à la baguette. Un de vos sorts encore en cours est interrompu lui aussi.",
  es="Cancela lo que estés lanzando antes de este hechizo (/stopcasting) -- por ejemplo el disparo con varita. Un hechizo tuyo que aún se esté lanzando también se cancela.",
  ru="Прерывает то, что вы сейчас применяете, перед этим заклинанием (/stopcasting) -- например, стрельбу из жезла. Ваше собственное ещё не завершённое заклинание тоже прерывается.")
E("Klickzauber: neuer Haken „Stopp“ je Belegung -- bricht vor dem Zauber ab, was du gerade wirkst, etwa das Schießen mit dem Zauberstab.",
  'Click Casting: new "Stop" checkbox per binding -- cancels whatever you are casting before the spell, for example shooting with a wand.',
  fr="Click Casting\xa0: nouvelle case «\xa0Stop\xa0» par affectation -- interrompt ce que vous lancez avant le sort, par exemple le tir à la baguette.",
  es="Click Casting: nueva casilla \"Parar\" por asignación -- cancela lo que estés lanzando antes del hechizo, por ejemplo el disparo con varita.",
  ru="Click Casting: новая галочка «Стоп» для каждой привязки -- прерывает то, что вы сейчас применяете, перед заклинанием, например стрельбу из жезла.")
E("Wirkt nach dem Kampf.", "Takes effect after combat.", fr="Prend effet après le combat.", es="Surte efecto tras el combate.", ru="Вступит в силу после боя.")
E("Rechtsklick auf den Minimapknopf öffnet jetzt Schnellschalter: Unitframes verschieben, Ziel des Mitglieds und Aktionsliste.",
  "Right-clicking the minimap button now opens quick toggles: Move Unit Frames, Member's Target and Action Log.",
  fr="Un clic droit sur le bouton de la minicarte ouvre désormais des bascules rapides\xa0: déplacer les cadres, cible du membre et journal d’actions.",
  es="El clic derecho en el botón del minimapa abre ahora conmutadores rápidos: mover marcos, objetivo del miembro y registro de acciones.",
  ru="Правый щелчок по кнопке у миникарты теперь открывает быстрые переключатели: перемещение рамок, цель участника и журнал действий.")
E("Tankfenster", "Tank Window", fr="Fenêtre des tanks", es="Ventana de tanques", ru="Окно танков")
E("Schnellschalter am Minimapknopf: dazu das Tankfenster.", "Quick toggles on the minimap button: the tank window has been added.", fr="Bascules rapides du bouton de la minicarte\xa0: la fenêtre des tanks s’y ajoute.", es="Conmutadores rápidos del botón del minimapa: se añade la ventana de tanques.", ru="Быстрые переключатели кнопки у миникарты: добавлено окно танков.")
E("Füllrichtung", "Fill Direction", fr="Sens de remplissage", es="Dirección de llenado", ru="Направление заполнения")
E("Umbruch nach (0 = Rand)", "Wrap After (0 = Edge)", fr="Retour après (0 = bord)", es="Salto tras (0 = borde)", ru="Перенос после (0 = край)")
E("Nach rechts unten", "Right and Down", fr="Vers la droite et le bas", es="Hacia la derecha y abajo", ru="Вправо и вниз")
E("Nach links unten", "Left and Down", fr="Vers la gauche et le bas", es="Hacia la izquierda y abajo", ru="Влево и вниз")
E("Nach rechts oben", "Right and Up", fr="Vers la droite et le haut", es="Hacia la derecha y arriba", ru="Вправо и вверх")
E("Nach links oben", "Left and Up", fr="Vers la gauche et le haut", es="Hacia la izquierda y arriba", ru="Влево и вверх")
E("Wohin weitere Symbole und neue Reihen oder Spalten wachsen. Das erste Symbol bleibt an seinem Platz. „Nach links“ füllt von rechts nach links.",
  'Where further icons and new rows or columns grow. The first icon stays in place. "Left" fills from right to left.',
  fr="Vers où poussent les icônes suivantes et les nouvelles rangées ou colonnes. La première icône reste à sa place. «\xa0Vers la gauche\xa0» remplit de droite à gauche.",
  es="Hacia dónde crecen los iconos siguientes y las nuevas filas o columnas. El primer icono se queda en su sitio. \"Hacia la izquierda\" llena de derecha a izquierda.",
  ru="Куда растут следующие значки и новые ряды или столбцы. Первый значок остаётся на месте. «Влево» заполняет справа налево.")
E("Nach so vielen Symbolen beginnt eine neue Reihe, bei „Senkrecht stapeln“ eine neue Spalte. 0 bricht erst am Rand des Unitframes um.",
  'After this many icons a new row starts, with "Stack Vertically" a new column. 0 only wraps at the edge of the unit frame.',
  fr="Après ce nombre d’icônes commence une nouvelle rangée, ou une nouvelle colonne avec «\xa0Empiler verticalement\xa0». 0 ne passe à la suite qu’au bord du cadre.",
  es="Tras este número de iconos empieza una fila nueva, o una columna nueva con \"Apilar en vertical\". 0 solo salta en el borde del marco.",
  ru="После стольких значков начинается новый ряд, а при вертикальной укладке – новый столбец. 0 переносит только у края рамки.")
E("Aurenindikatoren: neu „Füllrichtung“ und „Umbruch nach“ -- Buffs und Debuffs können von rechts nach links oder nach oben wachsen und nach einer festen Zahl umbrechen.",
  'Aura indicators: new "Fill Direction" and "Wrap After" -- buffs and debuffs can grow from right to left or upwards and wrap after a fixed number.',
  fr="Indicateurs d’auras\xa0: nouveaux «\xa0Sens de remplissage\xa0» et «\xa0Retour après\xa0» -- améliorations et affaiblissements peuvent pousser de droite à gauche ou vers le haut et passer à la suite après un nombre fixe.",
  es="Indicadores de auras: nuevos \"Dirección de llenado\" y \"Salto tras\" -- beneficios y perjuicios pueden crecer de derecha a izquierda o hacia arriba y saltar tras un número fijo.",
  ru="Индикаторы аур: новые «Направление заполнения» и «Перенос после» -- баффы и дебаффы могут расти справа налево или вверх и переноситься после заданного числа.")
E("Aussehen je Zauber", "Appearance per Spell", fr="Apparence par sort", es="Apariencia por hechizo", ru="Вид для каждого заклинания")
E("1  Zauber wählen", "1  Choose Spell", fr="1  Choisir le sort", es="1  Elegir hechizo", ru="1  Выбрать заклинание")
E("Eingerichtet", "Configured", fr="Configurés", es="Configurados", ru="Настроены")
E("Neu einrichten", "Set Up New", fr="Configurer un nouveau", es="Configurar nuevo", ru="Настроить новое")
E("Noch kein Zauber eingerichtet.", "No spell configured yet.", fr="Aucun sort configuré pour l’instant.", es="Aún no hay ningún hechizo configurado.", ru="Пока не настроено ни одного заклинания.")
E("Diesen Zauber entfernen", "Remove This Spell", fr="Retirer ce sort", es="Quitar este hechizo", ru="Убрать это заклинание")
E("Wie ein Buff erscheint: als Zaubersymbol, Farbfläche, Farbverlauf oder Form. Gilt für das, was in Schritt 1 gewählt ist.",
  "How a buff appears: as spell icon, color area, color gradient or shape. Applies to whatever is selected in step 1.",
  fr="Comment une amélioration apparaît\xa0: icône du sort, aplat de couleur, dégradé ou forme. Vaut pour ce qui est choisi à l’étape 1.",
  es="Cómo aparece un beneficio: como icono del hechizo, área de color, degradado o forma. Vale para lo elegido en el paso 1.",
  ru="Как выглядит бафф: значок заклинания, цветная заливка, градиент или фигура. Действует для того, что выбрано на шаге 1.")
E("Die Farbe von Fläche, Verlauf, Form und Laufzeit-Balken. Gilt für das, was in Schritt 1 gewählt ist.",
  "The color of area, gradient, shape and duration bar. Applies to whatever is selected in step 1.",
  fr="La couleur de l’aplat, du dégradé, de la forme et de la barre de durée. Vaut pour ce qui est choisi à l’étape 1.",
  es="El color del área, el degradado, la forma y la barra de duración. Vale para lo elegido en el paso 1.",
  ru="Цвет заливки, градиента, фигуры и полосы длительности. Действует для того, что выбрано на шаге 1.")
E("Wessen Aussehen Schritt 2 zeigt und ändert. Ein Buff unter „Neu einrichten“ wird aufgenommen und steht dann vorn in der Reihe; höchstens acht je Indikator. Die Liste zeigt Buffs, die Sana schon gesehen hat.",
  'Whose appearance step 2 shows and changes. A buff under "Set Up New" is added and then comes first in the row; at most eight per indicator. The list shows buffs Sana has already seen.',
  fr="L’apparence de qui l’étape 2 montre et modifie. Une amélioration sous «\xa0Configurer un nouveau\xa0» est ajoutée et passe en tête de rangée\xa0; huit au plus par indicateur. La liste montre les améliorations que Sana a déjà vues.",
  es="De quién es la apariencia que el paso 2 muestra y cambia. Un beneficio bajo \"Configurar nuevo\" se añade y pasa al principio de la fila; ocho como máximo por indicador. La lista muestra los beneficios que Sana ya ha visto.",
  ru="Чей вид показывает и меняет шаг 2. Бафф из раздела «Настроить новое» добавляется и встаёт в начало ряда; не больше восьми на индикатор. В списке – баффы, которые Sana уже видела.")
E("Im Designer den Indikator „Buffs“ oder „Dauerbuffs“ wählen, Lasche „Anzeige“. Bei „1  Zauber wählen“ den Zauber unter „Neu einrichten“ nehmen, dann bei 2 Darstellung und Farbe einstellen. Für jeden weiteren Zauber wiederholen. Ohne den Haken „Übrige Buffs zeigen“ erscheinen nur diese.",
  'In the designer pick the "Buffs" or "Long Buffs" indicator, "Display" tab. At "1  Choose Spell" take the spell under "Set Up New", then set display and color at 2. Repeat for each further spell. Without the "Show Other Buffs" tick only these appear.',
  fr="Dans le Concepteur, choisissez l’indicateur «\xa0Améliorations\xa0» ou «\xa0Améliorations longues\xa0», onglet «\xa0Affichage\xa0». À «\xa01  Choisir le sort\xa0», prenez le sort sous «\xa0Configurer un nouveau\xa0», puis réglez le style et la couleur à l’étape 2. Répétez pour chaque autre sort. Sans la case «\xa0Afficher les autres\xa0», seuls ceux-ci apparaissent.",
  es="En el diseñador, elige el indicador \"Beneficios\" o \"Beneficios largos\", pestaña \"Visualización\". En \"1  Elegir hechizo\" toma el hechizo bajo \"Configurar nuevo\" y luego ajusta estilo y color en el paso 2. Repite para cada hechizo adicional. Sin la casilla \"Mostrar otros beneficios\" solo aparecen estos.",
  ru="В конструкторе выберите индикатор «Баффы» или «Долгие баффы», вкладка «Вид». В списке «1  Выбрать заклинание» возьмите заклинание из раздела «Настроить новое», затем на шаге 2 задайте отображение и цвет. Повторите для каждого следующего заклинания. Без флажка показа остальных баффов появятся только они.")
E("Designer: „Aussehen je Zauber“ ist jetzt ein Ablauf in zwei Schritten -- Zauber wählen, Darstellung und Farbe festlegen. Eine Liste statt zwei, und eine Zeile zeigt, was schon eingerichtet ist.",
  'Designer: "Appearance per Spell" is now a two-step flow -- choose the spell, then set display and color. One list instead of two, and a line shows what is already configured.',
  fr="Concepteur\xa0: «\xa0Apparence par sort\xa0» est désormais un parcours en deux étapes -- choisir le sort, puis régler style et couleur. Une liste au lieu de deux, et une ligne montre ce qui est déjà configuré.",
  es="Diseñador: \"Apariencia por hechizo\" es ahora un flujo en dos pasos -- elegir el hechizo y luego ajustar estilo y color. Una lista en lugar de dos, y una línea muestra lo ya configurado.",
  ru="Конструктор: «Вид для каждого заклинания» теперь проходит в два шага -- выбрать заклинание, затем задать отображение и цвет. Один список вместо двух, и строка показывает, что уже настроено.")
E("Im Kampf lassen sich Unitframes nicht verschieben.", "Unit frames cannot be moved in combat.", fr="Les cadres d’unité ne peuvent pas être déplacés en combat.", es="Los marcos de unidad no se pueden mover en combate.", ru="В бою рамки перемещать нельзя.")
E("Schriftfarbe je Klasse", "Text Color per Class", fr="Couleur du texte par classe", es="Color de texto por clase", ru="Цвет текста по классам")
E("Farbe dieser Klasse", "Color for This Class", fr="Couleur de cette classe", es="Color de esta clase", ru="Цвет этого класса")
E("Eigene Farbe dieser Klasse entfernen", "Remove This Class's Color", fr="Retirer la couleur de cette classe", es="Quitar el color de esta clase", ru="Убрать цвет этого класса")
E("Eine eigene Schriftfarbe für einzelne Klassen, etwa dunkle Schrift für Priester auf dem hellen Balken. Sie hat Vorrang vor Farbe und Klassenfarbe und gilt nur für Spieler. Erst die Klasse wählen, dann rechts die Farbe.",
  "A custom text color for individual classes, for example dark text for priests on the light bar. It takes priority over color and class color and applies to players only. Choose the class first, then the color on the right.",
  fr="Une couleur de texte propre à certaines classes, par exemple un texte sombre pour les prêtres sur la barre claire. Elle prime sur la couleur et la couleur de classe et ne vaut que pour les joueurs. Choisissez d’abord la classe, puis la couleur à droite.",
  es="Un color de texto propio para clases concretas, por ejemplo texto oscuro para sacerdotes sobre la barra clara. Tiene prioridad sobre el color y el color de clase y solo vale para jugadores. Elige primero la clase y luego el color a la derecha.",
  ru="Свой цвет текста для отдельных классов – например, тёмный текст для жрецов на светлой полосе. Он важнее обычного цвета и цвета класса и действует только для игроков. Сначала выберите класс, затем цвет справа.")
E("Die eigene Schriftfarbe der links gewählten Klasse. Ohne eigene Farbe zeigt das Feld die Farbe des Indikators.",
  "The custom text color of the class selected on the left. Without a custom color the field shows the indicator's color.",
  fr="La couleur de texte propre à la classe choisie à gauche. Sans couleur propre, le champ montre la couleur de l’indicateur.",
  es="El color de texto propio de la clase elegida a la izquierda. Sin color propio, el campo muestra el color del indicador.",
  ru="Свой цвет текста для класса, выбранного слева. Без своего цвета поле показывает цвет индикатора.")
E("Namenstext und andere Textindikatoren: eigene Schriftfarbe je Klasse -- zum Beispiel dunkle Schrift für Priester auf dem hellen Klassenbalken.",
  "Name text and other text indicators: custom text color per class -- for example dark text for priests on the light class-colored bar.",
  fr="Texte du nom et autres indicateurs de texte\xa0: couleur de texte propre à chaque classe -- par exemple un texte sombre pour les prêtres sur la barre claire aux couleurs de la classe.",
  es="Texto del nombre y otros indicadores de texto: color de texto propio por clase -- por ejemplo texto oscuro para sacerdotes sobre la barra clara con color de clase.",
  ru="Текст имени и другие текстовые индикаторы: свой цвет текста для каждого класса -- например, тёмный текст для жрецов на светлой полосе в цвете класса.")
E("Aggroanzeige: der Rahmen bleibt im Kampf nicht mehr stehen, wenn das Ziel wechselt oder wegfällt. Ein neues Profil hat ihn von Anfang an, und im Schlachtzug fällt viel Rechenarbeit weg.",
  "Threat display: the border no longer gets stuck in combat when your target changes or is lost, and a new profile has it from the start. Far less work per threat event in raids.",
  fr="Affichage de la menace\xa0: la bordure ne reste plus figée en combat quand la cible change ou disparaît, et un nouveau profil l'a dès le départ. Beaucoup moins de calcul par évènement de menace en raid.",
  es="Indicador de amenaza: el borde ya no se queda fijo en combate cuando el objetivo cambia o desaparece, y un perfil nuevo lo tiene desde el principio. Mucho menos trabajo por evento de amenaza en banda.",
  ru="Индикатор угрозы: рамка больше не застывает в бою, когда цель меняется или пропадает, а новый профиль получает её сразу. В рейде намного меньше работы на каждое событие угрозы.")
E("Designer aufgeräumt: Felder stehen nur noch dort, wo sie wirken (Text, Texturpfad, Senkrecht stapeln); die wirkungslose „Randfarbe“ bei Debuffs ist weg. Die Hilfe nennt jetzt alle Befehle.",
  "Designer tidied up: fields now only appear where they have an effect (Text, Texture Path, Stack Vertically); the ineffective \"Border Color\" for debuffs is gone. The help now lists every command.",
  fr="Designer rangé\xa0: les champs n'apparaissent plus que là où ils agissent (Texte, Chemin de texture, Empiler verticalement)\xa0; la «\xa0Couleur de bordure\xa0» sans effet des affaiblissements a disparu. L'aide cite désormais toutes les commandes.",
  es="Diseñador ordenado: los campos solo aparecen donde tienen efecto (Texto, Ruta de textura, Apilar en vertical); el \"Color del borde\" sin efecto de los perjuicios ya no está. La ayuda nombra ahora todos los comandos.",
  ru="Дизайнер приведён в порядок: поля показываются только там, где они действуют (Текст, Путь к текстуре, В столбик); бездействующий «Цвет каймы» у дебаффов убран. Справка теперь называет все команды.")
E("Statustext: „Trinkt“ geht jetzt vor „AFK“ -- wer trinkt, ohne den AFK-Status zu verlassen, wird als trinkend gezeigt.",
  "Status text: \"Drinking\" now takes precedence over \"AFK\" -- someone drinking without leaving AFK is shown as drinking.",
  fr="Texte d'état\xa0: «\xa0Boit\xa0» passe désormais avant «\xa0AFK\xa0» -- qui boit sans quitter l'état AFK est affiché comme buvant.",
  es="Texto de estado: \"Bebiendo\" va ahora antes que \"AFK\" -- quien bebe sin salir del estado AFK se muestra bebiendo.",
  ru="Текст состояния: «Пьет» теперь важнее «AFK» -- кто пьет, не выходя из AFK, показывается как пьющий.")
E("Im Kampf: wer während des Kampfes in die Gruppe kommt, hat danach ein Unitframe in richtiger Größe. Ein Verschieben, das in den Kampf hineinreicht, endet sauber bei Kampfbeginn.",
  "In combat: someone who joins the group during combat gets a unit frame of the right size afterwards. Moving a frame that runs into combat now ends cleanly when combat starts.",
  fr="En combat\xa0: qui rejoint le groupe pendant le combat a ensuite un cadre d'unité à la bonne taille. Un déplacement qui déborde sur le combat se termine proprement au début du combat.",
  es="En combate: quien se une al grupo durante el combate tiene después un marco de unidad del tamaño correcto. Un movimiento que se alarga hasta el combate termina limpiamente al empezar el combate.",
  ru="В бою: тот, кто вступил в группу во время боя, после него получает фрейм правильного размера. Перетаскивание, затянувшееся до боя, аккуратно завершается с началом боя.")
E("Profile: ein neues, leeres Profil hat jetzt von Anfang an Buffs, Debuffs und Entfernbares. Beim Anmelden gelten Aktionsliste und Auren des eigenen Profils, nicht die des Charakters davor.",
  "Profiles: a new, empty profile now has buffs, debuffs and the dispellable slot from the start. On login the action log and auras of your own profile apply, not those of the previous character.",
  fr="Profils\xa0: un nouveau profil vide a désormais dès le départ les améliorations, les affaiblissements et l'emplacement des effets dissipables. À la connexion, le journal d'actions et les auras de votre propre profil s'appliquent, pas ceux du personnage précédent.",
  es="Perfiles: un perfil nuevo y vacío tiene ahora desde el principio beneficios, perjuicios y el hueco de lo disipable. Al conectarse valen el registro de acciones y las auras del perfil propio, no los del personaje anterior.",
  ru="Профили: новый пустой профиль теперь сразу содержит баффы, дебаффы и место для рассеиваемого. При входе действуют журнал действий и ауры собственного профиля, а не предыдущего персонажа.")
E("Anzeige: der Farbverlauf des Lebensbalkens folgt jetzt dem Leben. Rückt im Kampf jemand in der Gruppe nach, stimmen Name und Farbe sofort. Das graue Portrait folgt Tod und Belebung.",
  "Display: the health bar's color gradient now follows health. When someone moves up in the group during combat, name and color are right at once. The gray portrait follows death and resurrection.",
  fr="Affichage\xa0: le dégradé de couleur de la barre de vie suit désormais la vie. Quand quelqu'un remonte dans le groupe en combat, le nom et la couleur sont justes aussitôt. Le portrait gris suit la mort et la résurrection.",
  es="Visualización: el degradado de color de la barra de salud sigue ahora a la salud. Cuando alguien sube de puesto en el grupo en combate, nombre y color son correctos al instante. El retrato gris sigue a la muerte y la resurrección.",
  ru="Отображение: градиент цвета полосы здоровья теперь следует за здоровьем. Когда в бою кто-то сдвигается в группе, имя и цвет сразу верны. Серый портрет следует за смертью и воскрешением.")
E('Schlachtzug: weniger Arbeit bei Gruppenereignissen. Wer schon auf seinem Unitframe steht, wird nicht mehr bei jeder Änderung der Gruppe neu aufgebaut. Gruppenziele frischen nur auf, was sie zeigen.',
  'Raid: less work on group events. Whoever already sits on their unit frame is no longer rebuilt on every group change. Group targets refresh only what they show.',
  fr="Raid\xa0: moins de travail lors des événements de groupe. Qui est déjà sur son cadre d'unité n'est plus reconstruit à chaque changement. Les cibles du groupe n'actualisent que ce qu'elles affichent.",
  es='Banda: menos trabajo en los eventos de grupo. Quien ya está en su marco de unidad no se reconstruye con cada cambio del grupo. Los objetivos del grupo solo actualizan lo que muestran.',
  ru='Рейд: меньше работы при событиях группы. Тот, кто уже стоит на своей рамке, больше не перестраивается при каждом изменении группы. Цели группы обновляют только то, что показывают.')
E('Wählt die angeklickte Einheit zusätzlich als Ziel an (/target), bevor der Zauber gewirkt wird. Das Ziel wechselt auch dann, wenn der Zauber nicht gelingt.',
  'Also targets the clicked unit (/target) before the spell is cast. Your target changes even if the spell fails.',
  fr="Cible aussi l'unité cliquée (/target) avant de lancer le sort. Votre cible change même si le sort échoue.",
  es='Además selecciona como objetivo la unidad pulsada (/target) antes de lanzar el hechizo. Tu objetivo cambia aunque el hechizo falle.',
  ru='Дополнительно выбирает нажатую единицу целью (/target) перед применением заклинания. Цель меняется, даже если заклинание не удалось.')
E('Klickzauber: neuer Haken „Ziel“ je Belegung -- wählt die angeklickte Einheit zusätzlich als Ziel an, bevor der Zauber gewirkt wird.',
  'Click Casting: new "Target" checkbox per binding -- also targets the clicked unit before the spell is cast.',
  fr="Click Casting\xa0: nouvelle case «\xa0Cible\xa0» par affectation -- cible aussi l'unité cliquée avant de lancer le sort.",
  es='Click Casting: nueva casilla "Objetivo" por asignación -- además selecciona como objetivo la unidad pulsada antes de lanzar el hechizo.',
  ru='Click Casting: новая галочка «Цель» для каждой привязки -- дополнительно выбирает нажатую единицу целью перед применением заклинания.')
E('Verschieben: öffnest du den Bearbeitungsmodus des Spiels, lassen sich auch diese Unitframes an den blauen Flächen ziehen. Beim Schließen verschwinden die Flächen wieder.',
  "Moving: when you open the game's Edit Mode, these unit frames can be dragged by their blue handles too. The handles disappear again when you close it.",
  fr="Déplacement\xa0: quand vous ouvrez le mode Édition du jeu, ces cadres d'unité se déplacent aussi par leurs surfaces bleues. Elles disparaissent à la fermeture.",
  es='Mover: al abrir el modo de edición del juego, estos marcos de unidad también se arrastran por sus superficies azules. Desaparecen de nuevo al cerrarlo.',
  ru='Перемещение: при открытии режима редактирования игры эти рамки тоже можно перетаскивать за синие области. При закрытии они снова исчезают.')
E('Bearbeitungsmodus: diese Unitframes tragen dort jetzt denselben Auswahlrahmen wie die Elemente des Spiels -- blau, angeklickt gelb mit Namen -- und lassen sich daran ziehen.',
  "Edit Mode: these unit frames now wear the same selection frame there as the game's own elements -- blue, yellow with their name once clicked -- and can be dragged by it.",
  fr="Mode Édition\xa0: ces cadres d'unité y portent désormais le même cadre de sélection que les éléments du jeu -- bleu, jaune avec leur nom après un clic -- et se déplacent par lui.",
  es='Modo de edición: estos marcos de unidad llevan ahí el mismo marco de selección que los elementos del juego -- azul, amarillo con su nombre al pulsarlos -- y se arrastran por él.',
  ru='Режим редактирования: эти рамки теперь получают там ту же рамку выделения, что и элементы игры -- синюю, после щелчка жёлтую с названием -- и перетаскиваются за неё.')
E('Bearbeitungsmodus: neben dem Fenster des Spiels steht jetzt ein Feld mit einem Haken je Unitframe -- ohne Haken zeigt es dort keinen Auswahlrahmen.',
  "Edit Mode: next to the game's window there is now a panel with one checkbox per unit frame -- unchecked, that frame shows no selection frame there.",
  fr="Mode Édition\xa0: à côté de la fenêtre du jeu se trouve désormais un panneau avec une case par cadre d'unité -- décochée, ce cadre n'y affiche pas de cadre de sélection.",
  es='Modo de edición: junto a la ventana del juego hay ahora un panel con una casilla por marco de unidad -- sin marcar, ese marco no muestra ahí marco de selección.',
  ru='Режим редактирования: рядом с окном игры теперь есть панель с галочкой для каждой рамки -- без галочки рамка не показывает там рамку выделения.')
E('Bearbeitungsmodus: ein angeklicktes Unitframe öffnet jetzt einen kleinen Dialog -- eigene Skalierung als Regler, „In die Bildmitte“ und ein Knopf zu den Einstellungen.',
  'Edit Mode: clicking a unit frame now opens a small dialog -- its own scale as a slider, "To Screen Center" and a button to the settings.',
  fr="Mode Édition\xa0: cliquer sur un cadre d'unité ouvre désormais une petite fenêtre -- son échelle propre en curseur, «\xa0Au centre de l'écran\xa0» et un bouton vers les réglages.",
  es='Modo de edición: al pulsar un marco de unidad se abre ahora un pequeño diálogo -- su escala propia como deslizador, "Al centro de la pantalla" y un botón a los ajustes.',
  ru='Режим редактирования: щелчок по рамке теперь открывает небольшое окно -- собственный масштаб ползунком, «В центр экрана» и кнопка настроек.')
E('Gruppe: geht im Kampf jemand und kommt im selben Kampf Ersatz, bleibt sein Unitframe danach nicht mehr leer. Nach einem Ladebildschirm werden alle Unitframes wieder ganz aufgefrischt.',
  'Group: if someone leaves during combat and a replacement arrives in the same fight, their unit frame no longer ends up empty. After a loading screen all unit frames are fully refreshed again.',
  fr="Groupe\xa0: si quelqu'un part en combat et qu'un remplaçant arrive pendant ce combat, son cadre d'unité ne reste plus vide. Après un écran de chargement, tous les cadres sont de nouveau actualisés.",
  es='Grupo: si alguien se va en combate y llega un sustituto en el mismo combate, su marco de unidad ya no queda vacío. Tras una pantalla de carga, todos los marcos se actualizan de nuevo por completo.',
  ru='Группа: если кто-то уходит в бою и в том же бою приходит замена, его рамка больше не остаётся пустой. После экрана загрузки все рамки снова обновляются полностью.')
E('Bearbeitungsmodus: öffnet man von dort Schnelltasten oder Einstellungen, gehen Auswahlrahmen und Feld jetzt mit. Passt das Feld nicht zweispaltig neben das Fenster des Spiels, wird es einspaltig.',
  'Edit Mode: opening keybindings or settings from there now hides the selection frames and the panel too. If the panel does not fit in two columns beside the Edit Mode window, it uses one.',
  fr="Mode Édition\xa0: ouvrir les raccourcis ou les options depuis ce mode masque aussi les cadres de sélection et le panneau. S'il ne tient pas sur deux colonnes à côté de la fenêtre, il passe à une.",
  es='Modo de edición: al abrir atajos u opciones desde ahí, los marcos de selección y el panel también se ocultan. Si el panel no cabe en dos columnas junto a la ventana, pasa a una.',
  ru='Режим редактирования: при открытии назначения клавиш или настроек рамки выбора и панель теперь тоже скрываются. Если панель не помещается в две колонки рядом с окном, она становится одноколоночной.')
E('Verschieben: im Kampf verschwinden die Griffe jetzt und nehmen keine Klicks mehr weg -- wer das Verschieben anließ, kann wieder heilen. Nach dem Kampf stehen sie wieder da.',
  'Movers: they now disappear in combat and no longer swallow clicks -- if you left movers on, you can heal again. After combat they are back.',
  fr="Déplacement\xa0: en combat, les poignées disparaissent désormais et n'interceptent plus les clics -- vous pouvez de nouveau soigner. Après le combat, elles reviennent.",
  es='Mover: en combate los tiradores ahora desaparecen y ya no interceptan los clics -- si los dejaste activos, puedes volver a sanar. Tras el combate vuelven.',
  ru='Перемещение: в бою захваты теперь исчезают и больше не перехватывают щелчки -- если перемещение осталось включённым, лечить снова можно. После боя они возвращаются.')
E('Tanks, Begleiter und eigene Fenster: wechselt im Kampf, wer hinter einem Unitframe steht (anderer Dämon, Ersatztank), zeigt es sofort den Neuen statt bis zum Kampfende den Vorgänger.',
  'Tanks, group pets and custom windows: if whoever is behind a unit frame changes in combat (another demon, a replacement tank), it shows the new one at once instead of the previous one until combat ends.',
  fr="Tanks, familiers et fenêtres perso\xa0: si l'unité derrière un cadre change en combat (autre démon, tank remplaçant), il affiche aussitôt la nouvelle au lieu de l'ancienne jusqu'à la fin du combat.",
  es='Tanques, mascotas y ventanas propias: si en combate cambia quién está tras un marco de unidad (otro demonio, tanque sustituto), muestra al nuevo al instante en vez del anterior hasta acabar el combate.',
  ru='Танки, питомцы и свои окна: если в бою меняется тот, кто стоит за рамкой (другой демон, сменный танк), она сразу показывает нового, а не прежнего до конца боя.')
E('Statustext mit Uhr: „Tot 3:20“ beginnt nach einem Ladebildschirm nicht mehr bei 0:00. Tanks, Begleiter und eigene Fenster arbeiten bei Gruppenereignissen ohne Änderung sparsamer.',
  'Status text with timer: "Dead 3:20" no longer restarts at 0:00 after a loading screen. Tanks, group pets and custom windows do less work on group events that change nothing.',
  fr="Texte d'état avec minuteur\xa0: «\xa0Mort 3:20\xa0» ne repart plus de 0:00 après un écran de chargement. Tanks, familiers et fenêtres perso travaillent moins lors d'événements de groupe sans changement.",
  es='Texto de estado con reloj: "Muerto 3:20" ya no vuelve a 0:00 tras una pantalla de carga. Tanques, mascotas y ventanas propias trabajan menos en eventos de grupo sin cambios.',
  ru='Текст состояния с таймером: «Мёртв 3:20» больше не начинается с 0:00 после экрана загрузки. Танки, питомцы и свои окна меньше работают при событиях группы без изменений.')
E('Bannbare Debuffs: neuer Haken „Symbol blinkt“ im Designer -- das Symbol blinkt, solange ein entfernbarer Debuff anliegt.',
  'Dispellable Debuffs: new option "Blinking Icon" in the designer -- the icon blinks while a dispellable debuff is present.',
  fr="Affaiblissements dissipables\xa0: nouvelle option «\xa0Icône clignotante\xa0» dans le concepteur -- l'icône clignote tant qu'un affaiblissement dissipable est présent.",
  es='Perjuicios disipables: nueva opción "Icono parpadeante" en el diseñador -- el icono parpadea mientras haya un perjuicio disipable.',
  ru='Снимаемые дебаффы: новая опция «Мигающий значок» в конструкторе -- значок мигает, пока есть снимаемый дебафф.')
E('Wer beim Einladen außer Reichweite war, bekommt seine Klassenfarbe jetzt, sobald das Spiel seine Daten hat. Ein Buff, der einen fremden überschreibt, wird auch dann erkannt, wenn er neu ist.',
  "Someone invited while out of range now gets their class color as soon as the game has their data. A buff cast over someone else's is recognized even when it is new.",
  fr="Un joueur invité hors de portée reçoit sa couleur de classe dès que le jeu a ses données. Une amélioration lancée par-dessus celle d'un autre est reconnue même si elle est nouvelle.",
  es='Quien fue invitado fuera de alcance recibe su color de clase en cuanto el juego tiene sus datos. Un beneficio lanzado sobre el de otro se reconoce aunque sea nuevo.',
  ru='Приглашённый вне зоны видимости получает цвет класса, как только игра получит его данные. Бафф, наложенный поверх чужого, распознаётся, даже если он новый.')
E('Bannbare Debuffs: das Blinken des Symbols ist einstellbar -- zwei neue Regler im Designer, „Blinkdauer“ und „Blinktiefe“.',
  'Dispellable Debuffs: the blinking icon is adjustable -- two new sliders in the designer, "Blink Duration" and "Blink Depth".',
  fr="Affaiblissements dissipables\xa0: le clignotement de l'icône est réglable -- deux nouveaux curseurs dans le concepteur, «\xa0Durée du clignotement\xa0» et «\xa0Profondeur du clignotement\xa0».",
  es='Perjuicios disipables: el parpadeo del icono es ajustable -- dos nuevos deslizadores en el diseñador, "Duración del parpadeo" y "Profundidad del parpadeo".',
  ru='Снимаемые дебаффы: мигание значка настраивается -- два новых ползунка в конструкторе, «Длительность мигания» и «Глубина мигания».')
E('Neuer Indikator „Kontrollverlust“: zeigt, wenn jemand betäubt, in Furcht, verwandelt oder zum Schweigen gebracht ist -- als Symbol, Text oder Rand. Im Designer unter den Vorgaben.',
  'New indicator "Loss of Control": shows when someone is stunned, feared, polymorphed or silenced -- as icon, text or border. Find it among the designer presets.',
  fr="Nouvel indicateur «\xa0Perte de contrôle\xa0»\xa0: montre quand quelqu'un est étourdi, apeuré, métamorphosé ou réduit au silence -- en icône, texte ou bordure. Dans les préréglages du concepteur.",
  es='Nuevo indicador "Pérdida de control": muestra cuando alguien está aturdido, con miedo, polimorfado o silenciado -- como icono, texto o borde. En los ajustes predefinidos del diseñador.',
  ru='Новый индикатор «Потеря контроля»: показывает, когда кто-то оглушён, в страхе, превращён или немой -- значком, текстом или каймой. В заготовках конструктора.')
E("Private Aura", "Private Aura", fr="Aura privée", es="Aura privada", ru="Личная аура")
E("Private Aura 1", "Private Aura 1", fr="Aura privée 1", es="Aura privada 1", ru="Личная аура 1")
E("Private Aura 2", "Private Aura 2", fr="Aura privée 2", es="Aura privada 2", ru="Личная аура 2")
E('Neue Indikatoren „Private Aura 1“ und „Private Aura 2“: ein Platz am Unitframe, an den das Spiel die privaten Auren der Bosskämpfe selbst zeichnet. Im Designer unter den Vorgaben.',
  'New indicators "Private Aura 1" and "Private Aura 2": a spot on the unit frame where the game itself draws the private auras of boss encounters. In the designer under the presets.',
  fr="Nouveaux indicateurs « Aura privée 1 » et « Aura privée 2 » : un emplacement sur le cadre d'unité où le jeu dessine lui-même les auras privées des combats de boss. Dans le designer, parmi les préréglages.",
  es='Nuevos indicadores «Aura privada 1» y «Aura privada 2»: un lugar en el marco de unidad donde el propio juego dibuja las auras privadas de los jefes. En el diseñador, entre los ajustes predefinidos.',
  ru='Новые индикаторы «Личная аура 1» и «Личная аура 2»: место на рамке, куда игра сама рисует личные ауры боссов. В конструкторе среди заготовок.')
E("DND", "DND", fr="NPD", es="NM", ru="ДНД")
E("Assistent", "Assistant", fr="Assistant", es="Ayudante", ru="Помощник")
E("Haupttank", "Main Tank", fr="Tank principal", es="Tanque principal", ru="Главный танк")
E("Hauptassistent", "Main Assist", fr="Soutien principal", es="Ayudante principal", ru="Главный помощник")
E("Assistentensymbol", "Assistant Icon", fr="Icône d'assistant", es="Icono de ayudante", ru="Значок помощника")
E("Haupttanksymbol", "Main Tank Icon", fr="Icône de tank principal", es="Icono de tanque principal", ru="Значок главного танка")
E("Hauptassistentensymbol", "Main Assist Icon", fr="Icône de soutien principal", es="Icono de ayudante principal", ru="Значок главного помощника")
E('Drei neue Zeichen im Designer: Assistent, Haupttank und Hauptassistent. Und der Status zeigt jetzt auch „DND“ (Bitte nicht stören), nach AFK.',
  'Three new icons in the designer: Assistant, Main Tank and Main Assist. And the status now also shows "DND" (Do Not Disturb), after AFK.',
  fr="Trois nouvelles icônes dans le designer : assistant, tank principal et soutien principal. Et le statut affiche désormais aussi « NPD » (ne pas déranger), après ABS.",
  es='Tres iconos nuevos en el diseñador: ayudante, tanque principal y ayudante principal. Y el estado muestra ahora también «NM» (no molestar), después de Ausente.',
  ru='Три новых значка в конструкторе: помощник, главный танк и главный помощник. Статус теперь показывает и «ДНД» (не беспокоить), после «Отсутствует».')
E("Texte", "Texts", fr="Textes", es="Textos", ru="Тексты")
E("Leisten", "Bars", fr="Barres", es="Barras", ru="Полосы")
E("Gruppe und Rollen", "Group and Roles", fr="Groupe et rôles", es="Grupo y funciones", ru="Группа и роли")
E("Zustand", "State", fr="État", es="Estado", ru="Состояние")
E("Hervorhebung", "Highlights", fr="Mise en évidence", es="Resaltado", ru="Выделение")
E("Weitere", "More", fr="Autres", es="Otros", ru="Прочее")
E('Der Katalog im Designer ist jetzt nach Gruppen geteilt (Texte, Leisten, Auren, Gruppe und Rollen, Zustand, Hervorhebung, Aussehen) und klappt zur Seite auf – er passt damit auch auf Full HD.',
  'The catalog in the designer is now split into groups (Texts, Bars, Auras, Group and Roles, State, Highlights, Appearance) that open to the side, so it fits on Full HD as well.',
  fr="Le catalogue du designer est désormais divisé en groupes (textes, barres, auras, groupe et rôles, état, mise en évidence, apparence) qui s'ouvrent sur le côté ; il tient ainsi aussi en Full HD.",
  es='El catálogo del diseñador está ahora dividido en grupos (textos, barras, auras, grupo y funciones, estado, resaltado, aspecto) que se abren hacia un lado; así cabe también en Full HD.',
  ru='Каталог в конструкторе теперь разделён на группы (тексты, полосы, ауры, группа и роли, состояние, выделение, вид), которые раскрываются вбок, и помещается на Full HD.')
E('Angetippte Gegner sind grau: Wo „Reaktionsfarbe (NPC)“ angehakt ist, wird ein Gegner grau, den ein anderer zuerst getroffen hat.',
  'Tapped enemies are gray: wherever "Reaction Color (NPC)" is checked, an enemy that someone else hit first turns gray.',
  fr="Les ennemis déjà engagés sont gris : là où « Couleur de réaction (PNJ) » est cochée, un ennemi touché d'abord par un autre devient gris.",
  es='Los enemigos ya marcados son grises: donde esté activado «Color de reacción (PNJ)», un enemigo golpeado antes por otro se vuelve gris.',
  ru='Чужие противники серые: где отмечен «Цвет отношения (НИП)», противник, которого первым ударил другой игрок, становится серым.')
E('Die Ressourcenleiste zeigt in Bosskämpfen mit Sonderleiste die alternative Kraft eines Gruppenmitglieds (in Graubeige), wie Blizzards Schlachtzugsfenster.',
  "In boss encounters with a special bar, the resource bar shows a group member's alternate power (in gray-beige), like Blizzard's raid frames.",
  fr="Dans les combats de boss avec une barre spéciale, la barre de ressource affiche la puissance alternative d'un membre du groupe (en gris-beige), comme les cadres de raid de Blizzard.",
  es='En los combates contra jefes con barra especial, la barra de recursos muestra el poder alternativo de un miembro del grupo (en gris beige), como los marcos de banda de Blizzard.',
  ru='В боях с боссами с особой полосой полоса ресурса показывает альтернативную энергию участника группы (серо-бежевым), как рамки рейда Blizzard.')
E('Behoben: Nach dem Laden des Presets erbten Gruppenbegleiter, Tanks und eigene Fenster den Klickzauber der Gruppe nicht. Das wird beim Anmelden einmal nachgeholt.',
  'Fixed: after loading the preset, group pets, tanks and custom windows did not inherit the Click Casting of the group. This is made up for once at login.',
  fr="Corrigé : après le chargement du préréglage, les familiers du groupe, les tanks et les fenêtres personnalisées n'héritaient pas des sorts au clic du groupe. C'est rattrapé une fois à la connexion.",
  es='Corregido: tras cargar el ajuste predefinido, las mascotas del grupo, los tanques y las ventanas propias no heredaban los hechizos por clic del grupo. Se recupera una vez al iniciar sesión.',
  ru='Исправлено: после загрузки заготовки питомцы группы, танки и свои окна не наследовали заклинания по клику от группы. Это один раз исправляется при входе.')
E("Totem", "Totem", fr="Totem", es="Tótem", ru="Тотем")
E("Totem 1", "Totem 1", fr="Totem 1", es="Tótem 1", ru="Тотем 1")
E("Totem 2", "Totem 2", fr="Totem 2", es="Tótem 2", ru="Тотем 2")
E("Totem 3", "Totem 3", fr="Totem 3", es="Tótem 3", ru="Тотем 3")
E("Totem 4", "Totem 4", fr="Totem 4", es="Tótem 4", ru="Тотем 4")
E("Spricht", "Speaking", fr="Parle", es="Habla", ru="Говорит")
E("Spricht (Sprachchat)", "Speaking (Voice Chat)", fr="Parle (chat vocal)", es="Habla (chat de voz)", ru="Говорит (голосовой чат)")
E("Sprachchat-Symbol", "Voice Chat Icon", fr="Icône de chat vocal", es="Icono de chat de voz", ru="Значок голосового чата")
E("Ehrenstufe", "Honor Level", fr="Niveau d'honneur", es="Nivel de honor", ru="Уровень чести")
E("Kampfzahlen", "Combat Numbers", fr="Chiffres de combat", es="Números de combate", ru="Числа боя")
E('Neue Indikatoren im Designer: Totem 1 bis 4 (am eigenen Charakter), Sprachchat-Symbol, Ehrenstufe und Kampfzahlen. Die Rolle zeigt im Fahrzeug sofort das Fahrzeugzeichen.',
  'New indicators in the designer: Totem 1 to 4 (on your own character), Voice Chat Icon, Honor Level and Combat Numbers. In a vehicle, the role shows the vehicle icon right away.',
  fr="Nouveaux indicateurs dans le designer : totems 1 à 4 (sur votre personnage), icône de chat vocal, niveau d'honneur et chiffres de combat. En véhicule, le rôle affiche aussitôt l'icône de véhicule.",
  es='Nuevos indicadores en el diseñador: tótems 1 a 4 (en tu personaje), icono de chat de voz, nivel de honor y números de combate. En un vehículo, la función muestra enseguida el icono de vehículo.',
  ru='Новые индикаторы в конструкторе: тотемы 1–4 (на своём персонаже), значок голосового чата, уровень чести и числа боя. В транспорте роль сразу показывает значок транспорта.')
E('Die Unitframes nehmen jetzt Pings an: Wer ein Unitframe anpingt, pingt den Charakter, und ein angepingter Charakter trägt das Ping-Zeichen.',
  "The unit frames now accept pings: pinging a unit frame pings the character, and a pinged character carries the ping icon.",
  fr="Les cadres d'unité acceptent maintenant les pings : pinger un cadre pingue le personnage, et un personnage pingué porte l'icône de ping.",
  es='Los marcos de unidad aceptan ahora pings: hacer ping a un marco hace ping al personaje, y un personaje con ping lleva el icono de ping.',
  ru='Рамки теперь принимают метки: метка на рамке ставится на персонажа, а отмеченный персонаж показывает значок метки.')
E('Die Zauberleiste kennt jetzt aufgeladene Zauber (Rufer): Der Balken füllt sich, statt sich zu leeren, und wo die nächste Stufe beginnt, sitzt eine Marke.',
  'The cast bar now knows empowered spells (Evoker): the bar fills instead of draining, and a mark sits where the next stage begins.',
  fr="La barre d'incantation connaît maintenant les sorts surpuissants (évocateur) : la barre se remplit au lieu de se vider, et une marque indique où commence le palier suivant.",
  es='La barra de lanzamiento conoce ahora los hechizos potenciados (evocador): la barra se llena en lugar de vaciarse, y una marca señala dónde empieza la siguiente fase.',
  ru='Полоса заклинаний теперь знает усиливаемые заклинания (пробудитель): полоса заполняется, а не убывает, и метка показывает, где начинается следующая ступень.')
E("Ausgang", "Outcome", fr="Résultat", es="Resultado", ru="Исход")
E("Die Aktionsliste hat ein neues Fenster: Titelleiste, Kopfzeile mit Spalten, und am Griff rechts unten lässt es sich in Breite und Höhe ziehen.",
  "The action log has a new window: title bar, header row with columns, and a grip at the bottom right to resize it in width and height.",
  fr="Le journal d’actions a une nouvelle fenêtre\xa0: barre de titre, ligne d’en-tête avec colonnes, et une poignée en bas à droite pour la redimensionner en largeur et en hauteur.",
  es="El registro de acciones tiene una ventana nueva: barra de título, fila de encabezado con columnas y un tirador abajo a la derecha para cambiar su ancho y su alto.",
  ru="У журнала действий новое окно: строка заголовка, шапка со столбцами и уголок справа внизу, за который меняются ширина и высота.")
E("läuft", "casting", fr="en cours", es="en curso", ru="идёт")
E("Erfolg", "Success", fr="Réussi", es="Éxito", ru="Успех")
E("Fehlschlag", "Failed", fr="Échec", es="Fallo", ru="Неудача")
E("Abbruch", "Interrupted", fr="Interrompu", es="Interrumpido", ru="Прервано")
E("Die Liste zeigt jeden eigenen Zauber mit Uhrzeit, Ziel und Ausgang: läuft, Erfolg, Fehlschlag oder Abbruch. Das Neueste steht oben. Heilmengen zeigt sie nicht: das Kampflog ist auf diesem Client für Addons gesperrt. Das Fenster lässt sich mit der Maus verschieben und am Griff rechts unten in Breite und Höhe ziehen.",
  "The log shows each of your spells with time, target and outcome: casting, success, failed or interrupted. The newest is at the top. It does not show healing amounts: the combat log is closed to addons on this client. The window can be moved with the mouse and resized by the grip at the bottom right.",
  fr="Le journal affiche chacun de vos sorts avec l’heure, la cible et le résultat\xa0: en cours, réussi, échec ou interrompu. Le plus récent est en haut. Il n’affiche pas les montants de soins\xa0: le journal de combat est fermé aux addons sur ce client. La fenêtre se déplace à la souris et se redimensionne par la poignée en bas à droite.",
  es="El registro muestra cada uno de tus hechizos con hora, objetivo y resultado: en curso, éxito, fallo o interrumpido. Lo más reciente está arriba. No muestra cantidades de sanación: el registro de combate está cerrado a los addons en este cliente. La ventana se puede mover con el ratón y redimensionar con el tirador de abajo a la derecha.",
  ru="Журнал показывает каждое ваше заклинание со временем, целью и исходом: идёт, успех, неудача или прервано. Новое — сверху. Объём исцеления он не показывает: журнал боя на этом клиенте закрыт для аддонов. Окно можно перетаскивать мышью и менять его размер за уголок справа внизу.")
E("Zeigt ein kleines Fenster, das jeden eigenen Zauber mit Uhrzeit, Ziel und Ausgang mitschreibt. Aus kostet es nichts.",
  "Shows a small window that logs each of your spells with time, target and outcome. Turned off, it costs nothing.",
  fr="Affiche une petite fenêtre qui consigne chacun de vos sorts avec l’heure, la cible et le résultat. Désactivée, elle ne coûte rien.",
  es="Muestra una pequeña ventana que anota cada uno de tus hechizos con hora, objetivo y resultado. Desactivada, no cuesta nada.",
  ru="Показывает небольшое окно, которое записывает каждое ваше заклинание со временем, целью и исходом. В выключенном виде ничего не стоит.")
E("Wie viele Zauber das Fenster zugleich zeigt.", "How many spells the window shows at once.",
  fr="Combien de sorts la fenêtre affiche à la fois.", es="Cuántos hechizos muestra la ventana a la vez.",
  ru="Сколько заклинаний окно показывает одновременно.")
E("Wie groß das Fenster der Aktionsliste zeichnet.", "How large the action log window is drawn.",
  fr="La taille d’affichage de la fenêtre du journal d’actions.", es="El tamaño con que se dibuja la ventana del registro de acciones.",
  ru="Насколько крупно рисуется окно журнала действий.")
E("Neu und zum Einschalten: die Aktionsliste. Ein kleines Fenster schreibt jeden eigenen Zauber mit Uhrzeit, Ziel und Ausgang mit -- Lasche „Aktionsliste“ auf „Allgemein“.",
  'New and opt-in: the action log. A small window logs each of your spells with time, target and outcome -- "Action Log" tab on "General".',
  fr="Nouveau, à activer\xa0: le journal d’actions. Une petite fenêtre consigne chacun de vos sorts avec l’heure, la cible et le résultat -- onglet «\xa0Journal d’actions\xa0» sous «\xa0Général\xa0».",
  es="Nuevo y opcional: el registro de acciones. Una pequeña ventana anota cada uno de tus hechizos con hora, objetivo y resultado -- pestaña \"Registro de acciones\" en \"General\".",
  ru="Новое, по желанию: журнал действий. Небольшое окно записывает каждое ваше заклинание со временем, целью и исходом -- вкладка «Журнал действий» в разделе «Общее».")
E("Die Sprachauswahl steht jetzt auf „Einstellungen“ statt bei den Profilen.",
  'The language choice now lives on "Settings" instead of the profiles.',
  fr="Le choix de la langue se trouve désormais dans «\xa0Paramètres\xa0» et non plus dans les profils.",
  es="La elección de idioma está ahora en \"Ajustes\" en lugar de en los perfiles.",
  ru="Выбор языка теперь находится в «Настройках», а не в профилях.")
E("Gruppe mit Reiter", "Group with Title Tab",
  fr="Groupe avec onglet de titre", es="Grupo con pestaña de título", ru="Группа с ярлычком")
E("Blendet „Gruppe“ als kleinen Reiter über der linken oberen Ecke des Gruppenfensters ein. Am Reiter lässt sich das Fenster außerhalb des Kampfes ziehen.",
  'Shows "Group" as a small tab above the top left corner of the group window. Outside combat the window can be dragged by that tab.',
  fr="Affiche «\xa0Groupe\xa0» dans un petit onglet au-dessus du coin supérieur gauche de la fenêtre du groupe. Hors combat, la fenêtre se déplace en faisant glisser cet onglet.",
  es="Muestra \"Grupo\" como una pequeña pestaña sobre la esquina superior izquierda de la ventana del grupo. Fuera de combate, la ventana se puede arrastrar por esa pestaña.",
  ru="Показывает «Группа» маленьким ярлычком над левым верхним углом окна группы. Вне боя окно можно перетаскивать за этот ярлычок.")
E("Auch die Gruppe hat einen Reiter zum Ziehen: Haken „Gruppe mit Reiter“ auf der Lasche „Gruppe“.",
  'The group has a title tab for dragging too: check "Group with Title Tab" on the "Group" tab.',
  fr="Le groupe a lui aussi un onglet de titre pour le déplacer\xa0: cochez «\xa0Groupe avec onglet de titre\xa0» dans l’onglet «\xa0Groupe\xa0».",
  es="El grupo también tiene una pestaña de título para arrastrarlo: marca \"Grupo con pestaña de título\" en la pestaña \"Grupo\".",
  ru="У группы тоже есть ярлычок для перетаскивания: флажок «Группа с ярлычком» на вкладке «Группа».")
E("Rang an die Stufe des Ziels anpassen", "Match Rank to Target Level",
  fr="Adapter le rang au niveau de la cible", es="Ajustar el rango al nivel del objetivo",
  ru="Подбирать ранг под уровень цели")
E("Gilt für Zeilen mit „Max. Rang“: ein Gruppenmitglied, dessen Stufe für den höchsten Rang zu niedrig ist, bekommt den höchsten Rang, den es annimmt. Gilt nicht für Ziel und Fokus.",
  'Applies to rows with "Max Rank": a group member whose level is too low for the highest rank gets the highest rank it can receive. Does not apply to target and focus.',
  fr="S’applique aux lignes «\xa0Rang max.\xa0»\xa0: un membre du groupe dont le niveau est trop bas pour le rang le plus élevé reçoit le rang le plus élevé qu’il peut accepter. Ne s’applique pas à la cible ni à la focalisation.",
  es="Se aplica a las filas con \"Rango máx.\": un miembro del grupo con nivel demasiado bajo para el rango más alto recibe el rango más alto que admite. No se aplica al objetivo ni al enfoque.",
  ru="Действует для строк с «Макс. ранг»: участник группы, чей уровень слишком низок для высшего ранга, получает высший ранг, который он может принять. Не действует для цели и фокуса.")
E("Klickzauber mit „Max. Rang“ nehmen bei Gruppenmitgliedern mit zu niedriger Stufe automatisch den höchsten Rang, den das Mitglied annimmt.",
  'Click casts with "Max Rank" automatically use the highest rank a group member can receive when that member\'s level is too low.',
  fr="Les sorts à la souris en «\xa0Rang max.\xa0» utilisent automatiquement, pour un membre du groupe de niveau trop bas, le rang le plus élevé qu’il peut accepter.",
  es="Los lanzamientos con clic con \"Rango máx.\" usan automáticamente, para un miembro del grupo con nivel demasiado bajo, el rango más alto que admite.",
  ru="Заклинания по клику с «Макс. ранг» автоматически используют для участника группы со слишком низким уровнем высший ранг, который он может принять.")
E("Fenster mit Titelreiter lassen sich am Reiter ziehen -- außerhalb des Kampfes, ohne Bearbeitungsmodus.",
  "Windows with a title tab can be dragged by that tab – outside combat, without Edit Mode.",
  fr="Les fenêtres avec onglet de titre se déplacent en faisant glisser cet onglet – hors combat, sans le Mode Édition.",
  es="Las ventanas con pestaña de título se pueden arrastrar por esa pestaña: fuera de combate y sin el modo edición.",
  ru="Окна с ярлычком названия можно перетаскивать за этот ярлычок – вне боя и без режима редактирования.")
E("Besitzer des Begleiters", "Pet Owner",
  fr="Propriétaire du familier", es="Dueño de la mascota", ru="Владелец питомца")
E("Name mit Besitzer", "Name with Owner",
  fr="Nom avec propriétaire", es="Nombre con dueño", ru="Имя с владельцем")
E("Zwei neue Texte im Katalog des Designers zeigen, zu wem ein Begleiter gehört: „Besitzer des Begleiters“ und „Name mit Besitzer“.",
  'Two new texts in the designer catalog show whose pet it is: "Pet Owner" and "Name with Owner".',
  fr="Deux nouveaux textes du catalogue du Concepteur indiquent à qui appartient un familier\xa0: «\xa0Propriétaire du familier\xa0» et «\xa0Nom avec propriétaire\xa0».",
  es="Dos textos nuevos en el catálogo del Diseñador muestran de quién es una mascota: \"Dueño de la mascota\" y \"Nombre con dueño\".",
  ru="Два новых текста в каталоге Конструктора показывают, чей это питомец: «Владелец питомца» и «Имя с владельцем».")
# ---- Profil nach Ort (0.149.0)
E("Nach Ort",
  "By Place",
  fr="Par lieu",
  es="Por lugar",
  ru="По месту")
E("Profil nach Ort",
  "Profile by Place",
  fr="Profil par lieu",
  es="Perfil por lugar",
  ru="Профиль по месту")
E("Profil nach Ort wechseln",
  "Switch Profile by Place",
  fr="Changer de profil selon le lieu",
  es="Cambiar de perfil según el lugar",
  ru="Менять профиль по месту")
E("Offene Welt",
  "Open World",
  fr="Monde ouvert",
  es="Mundo abierto",
  ru="Открытый мир")
E("Dungeon",
  "Dungeon",
  fr="Donjon",
  es="Mazmorra",
  ru="Подземелье")
E("Schlachtfeld",
  "Battleground",
  fr="Champ de bataille",
  es="Campo de batalla",
  ru="Поле боя")
E("Arena",
  "Arena",
  fr="Arène",
  es="Arena",
  ru="Арена")
E("Szenario",
  "Scenario",
  fr="Scénario",
  es="Escenario",
  ru="Сценарий")
E("(nicht wechseln)",
  "(Do Not Switch)",
  fr="(ne pas changer)",
  es="(no cambiar)",
  ru="(не менять)")
E("Fenster ausblenden (experimentell)",
  "Hide Windows (Experimental)",
  fr="Masquer des fenêtres (expérimental)",
  es="Ocultar ventanas (experimental)",
  ru="Скрывать окна (экспериментально)")
E("Fenster ausblenden",
  "Hide Windows",
  fr="Masquer des fenêtres",
  es="Ocultar ventanas",
  ru="Скрывать окна")
E("Ausblenden",
  "Hide",
  fr="Masquer",
  es="Ocultar",
  ru="Скрывать")
E("Rahmennamen",
  "Frame Names",
  fr="Noms des cadres",
  es="Nombres de los marcos",
  ru="Имена рамок")
E("In allen Instanzen",
  "In All Instances",
  fr="Dans toutes les instances",
  es="En todas las estancias",
  ru="Во всех подземельях и рейдах, на полях боя и аренах")
E("In Dungeons und Schlachtzügen",
  "In Dungeons and Raids",
  fr="En donjon et en raid",
  es="En mazmorras y bandas",
  ru="В подземельях и рейдах")
E("Nur in Schlachtzügen",
  "In Raids Only",
  fr="En raid uniquement",
  es="Solo en bandas",
  ru="Только в рейдах")
E("Gewechselt wird beim Betreten eines Ortes, im Kampf nach dem Kampf. Ein Ort ohne Regel ändert nichts -- wer durch eine Regel gewechselt hat, bekommt dort sein vorheriges Profil zurück.",
  "Profiles switch when you enter a place, in combat after combat ends. A place without a rule changes nothing -- if a rule switched your profile, you get your previous profile back there.",
  fr="Le changement a lieu en entrant dans un lieu, en combat après le combat. Un lieu sans règle ne change rien – si une règle a changé votre profil, vous y retrouvez le profil précédent.",
  es="El cambio se hace al entrar en un lugar; en combate, tras el combate. Un lugar sin regla no cambia nada: si una regla cambió tu perfil, ahí recuperas el anterior.",
  ru="Профиль меняется при входе в место, в бою – после боя. Место без правила ничего не меняет: если профиль сменило правило, там вернется прежний профиль.")
E("|cffffd100Experimentell.|r Die Namen der Fenster zeigt /fstack; mehrere durch Komma trennen. Ein anderes Addon lässt sich nicht abschalten -- nur sein Fenster wird versteckt, es läuft weiter. Manche Addons zeigen ihr Fenster von selbst wieder; geschützte Fenster lassen sich im Kampf nicht stellen.",
  "|cffffd100Experimental.|r /fstack shows the names of windows; separate several with commas. Another addon cannot be switched off -- only its window is hidden, the addon keeps running. Some addons show their window again on their own; protected windows cannot be changed in combat.",
  fr="|cffffd100Expérimental.|r /fstack affiche les noms des fenêtres ; séparez-les par des virgules. Un autre addon ne peut pas être désactivé – seule sa fenêtre est masquée, il continue de tourner. Certains addons réaffichent leur fenêtre d’eux-mêmes ; les fenêtres protégées ne peuvent pas être modifiées en combat.",
  es="|cffffd100Experimental.|r /fstack muestra los nombres de las ventanas; separa varios con comas. Otro addon no se puede desactivar: solo se oculta su ventana y sigue funcionando. Algunos addons vuelven a mostrar su ventana por sí mismos; las ventanas protegidas no se pueden cambiar en combate.",
  ru="|cffffd100Экспериментально.|r Имена окон показывает /fstack; несколько имен разделяйте запятыми. Другой аддон отключить нельзя – скрывается только его окно, сам он продолжает работать. Некоторые аддоны сами показывают окно снова; защищенные окна нельзя менять в бою.")
E("Noch kein Fenster eingetragen.",
  "No window entered yet.",
  fr="Aucune fenêtre saisie pour l’instant.",
  es="Aún no hay ninguna ventana indicada.",
  ru="Окна пока не указаны.")
E("Alle eingetragenen Fenster gefunden.",
  "All entered windows were found.",
  fr="Toutes les fenêtres saisies ont été trouvées.",
  es="Se han encontrado todas las ventanas indicadas.",
  ru="Все указанные окна найдены.")
E("nicht gefunden",
  "not found",
  fr="introuvable",
  es="no encontrado",
  ru="не найдено")
E("wird nicht versteckt",
  "is never hidden",
  fr="n’est jamais masqué",
  es="no se oculta nunca",
  ru="не скрывается")
E("eigener Rahmen",
  "own frame",
  fr="cadre de l’addon",
  es="marco propio",
  ru="собственная рамка")
E("|cffff4040Das Profil nach Ort ist auf diesem Stand nicht zu haben.|r",
  "|cffff4040Profile by place is not available in this state.|r",
  fr="|cffff4040Le profil par lieu n’est pas disponible dans cet état.|r",
  es="|cffff4040El perfil por lugar no está disponible en este estado.|r",
  ru="|cffff4040Профиль по месту в этом состоянии недоступен.|r")
E("Lädt beim Betreten eines Ortes das Profil, das dort eingetragen ist. Im Kampf wird nach dem Kampf gewechselt.",
  "Loads the profile entered for a place when you enter it. In combat the switch happens after combat ends.",
  fr="Charge, en entrant dans un lieu, le profil qui lui est attribué. En combat, le changement a lieu après le combat.",
  es="Carga, al entrar en un lugar, el perfil asignado a él. En combate, el cambio se hace tras el combate.",
  ru="При входе в место загружает назначенный ему профиль. В бою профиль меняется после боя.")
E("Das Profil außerhalb jeder Instanz. Ohne Eintrag gilt dort wieder das Profil, das vor dem ersten Wechsel aktiv war.",
  "The profile outside any instance. Without an entry, the profile that was active before the first switch applies there again.",
  fr="Le profil hors de toute instance. Sans entrée, c’est le profil actif avant le premier changement qui s’y applique de nouveau.",
  es="El perfil fuera de cualquier estancia. Sin entrada, ahí vuelve a valer el perfil que estaba activo antes del primer cambio.",
  ru="Профиль вне подземелий и рейдов. Если не задан, там снова действует профиль, активный до первой смены.")
E("Das Profil in Dungeons für fünf Spieler.",
  "The profile in five-player dungeons.",
  fr="Le profil dans les donjons à cinq joueurs.",
  es="El perfil en mazmorras de cinco jugadores.",
  ru="Профиль в подземельях на пять игроков.")
E("Das Profil in Schlachtzugsinstanzen.",
  "The profile in raid instances.",
  fr="Le profil dans les instances de raid.",
  es="El perfil en estancias de banda.",
  ru="Профиль в рейдовых подземельях.")
E("Das Profil auf Schlachtfeldern.",
  "The profile in battlegrounds.",
  fr="Le profil sur les champs de bataille.",
  es="El perfil en campos de batalla.",
  ru="Профиль на полях боя.")
E("Das Profil in der Arena.",
  "The profile in the arena.",
  fr="Le profil en arène.",
  es="El perfil en la arena.",
  ru="Профиль на арене.")
E("Das Profil in Szenarien.",
  "The profile in scenarios.",
  fr="Le profil dans les scénarios.",
  es="El perfil en escenarios.",
  ru="Профиль в сценариях.")
E("Versteckt die unten genannten Fenster anderer Addons an den gewählten Orten und zeigt sie beim Verlassen wieder. Experimentell.",
  "Hides the windows of other addons named below at the chosen places and shows them again when you leave. Experimental.",
  fr="Masque, aux lieux choisis, les fenêtres d’autres addons indiquées ci-dessous et les réaffiche à la sortie. Expérimental.",
  es="Oculta en los lugares elegidos las ventanas de otros addons indicadas abajo y las vuelve a mostrar al salir. Experimental.",
  ru="Скрывает в выбранных местах указанные ниже окна других аддонов и показывает их снова при выходе. Экспериментально.")
E("An welchen Orten die Fenster versteckt werden.",
  "At which places the windows are hidden.",
  fr="Les lieux où les fenêtres sont masquées.",
  es="En qué lugares se ocultan las ventanas.",
  ru="В каких местах скрываются окна.")
E("Profil nach Ort: Seite „Profile“, Lasche „Nach Ort“ -- je Ort (Dungeon, Schlachtzug, Schlachtfeld ...) ein Profil, das beim Betreten geladen wird.",
  "Profile by place: \"Profiles\" page, \"By Place\" tab – one profile per place (dungeon, raid, battleground ...) that loads when you enter.",
  fr="Profil par lieu : page « Profils », onglet « Par lieu » – un profil par lieu (donjon, raid, champ de bataille…) chargé à l’entrée.",
  es="Perfil por lugar: página \"Perfiles\", pestaña \"Por lugar\": un perfil por lugar (mazmorra, banda, campo de batalla...) que se carga al entrar.",
  ru="Профиль по месту: страница «Профили», вкладка «По месту» – для каждого места (подземелье, рейд, поле боя…) свой профиль, который загружается при входе.")
E("Experimentell: an denselben Orten lassen sich Fenster anderer Addons ausblenden.",
  "Experimental: windows of other addons can be hidden at the same places.",
  fr="Expérimental : aux mêmes lieux, les fenêtres d’autres addons peuvent être masquées.",
  es="Experimental: en esos mismos lugares se pueden ocultar ventanas de otros addons.",
  ru="Экспериментально: в тех же местах можно скрывать окна других аддонов.")
E("Löschen, Export und Import", "Delete, Export and Import",
  fr="Suppression, export et import", es="Eliminar, exportar e importar",
  ru="Удаление, экспорт и импорт")
E("Welches Profil „Löschen“ und „Exportieren“ meinen. Die Auswahl wechselt das aktive Profil nicht. Das aktive Profil und „Standard“ lassen sich nicht löschen.",
  'Which profile "Delete" and "Export" refer to. The selection does not change the active profile. The active profile and "Standard" cannot be deleted.',
  fr="Le profil visé par «\xa0Supprimer\xa0» et «\xa0Exporter\xa0». La sélection ne change pas le profil actif. Le profil actif et «\xa0Standard\xa0» ne peuvent pas être supprimés.",
  es="A qué perfil se refieren \"Eliminar\" y \"Exportar\". La selección no cambia el perfil activo. El perfil activo y \"Standard\" no se pueden eliminar.",
  ru="К какому профилю относятся «Удалить» и «Экспорт». Выбор не меняет активный профиль. Активный профиль и «Standard» удалить нельзя.")
E("Profil für Löschen und Export", "Profile to Delete or Export",
  fr="Profil à supprimer ou exporter", es="Perfil para eliminar o exportar",
  ru="Профиль для удаления и экспорта")
E("Die Seite „Profile“ hat eine Auswahlliste für Löschen und Export -- gelöscht und exportiert wird das dort gewählte Profil.",
  'The "Profiles" page has a selection list for delete and export – the profile chosen there is deleted or exported.',
  fr="La page «\xa0Profils\xa0» propose une liste de sélection pour la suppression et l’export\xa0: c’est le profil choisi là qui est supprimé ou exporté.",
  es="La página \"Perfiles\" tiene una lista de selección para eliminar y exportar: se elimina o exporta el perfil elegido ahí.",
  ru="На странице «Профили» есть список выбора для удаления и экспорта: удаляется или экспортируется выбранный там профиль.")
E("Exportieren", "Export")
E("Importieren", "Import")
E("Kette", "String")
E("Ein Profil umfasst alle Einstellungen -- NICHT die Klickbelegung, die steht in der Lasche daneben. Der Wechsel wirkt sofort, im Kampf nach dem Kampf. Eingefügt wird immer als NEUES Profil.", "A profile holds all settings -- NOT the click bindings, those are on the tab next to this one. Switching takes effect immediately, in combat after combat ends. Importing always creates a NEW profile.")
E("sofort", "immediately", fr="immédiatement", es="de inmediato", ru="сразу")
E("nach dem Kampf", "after combat", fr="après le combat", es="tras el combate", ru="после боя")
E("schon aktiv", "already active", fr="déjà actif", es="ya activo", ru="уже активен")
E("Profile wechseln ohne /reload: die Auswahl auf der Seite „Profile“ wirkt sofort, im Kampf nach dem Kampf.",
  'Profiles switch without /reload: the selection on the "Profiles" page takes effect immediately, in combat after combat ends.',
  fr="Les profils changent sans /reload : la sélection de la page « Profils » prend effet immédiatement, en combat après le combat.",
  es="Los perfiles cambian sin /reload: la selección de la página \"Perfiles\" se aplica de inmediato; en combate, tras el combate.",
  ru="Профили переключаются без /reload: выбор на странице «Профили» действует сразу, в бою – после боя.")
E("Kette steht unten -- Strg+C kopiert sie.", "The string is below -- Ctrl+C copies it.")
E("|cffff4040Die Profile sind auf diesem Stand nicht zu haben.|r", "|cffff4040Profiles are not available in this state.|r")
E("|cffff4040Dieser Client kann Import und Export nicht (C_EncodingUtil fehlt).|r", "|cffff4040This client cannot import or export (C_EncodingUtil is missing).|r")
E("Klickprofil wählen", "Choose Click Profile")
E("Ein Klickprofil ist die Belegung ALLER sechs Unitframes. Der Wechsel wirkt sofort (im Kampf nach dem Kampf) -- belegt wird auf der Seite |cff66ccffKlickzauber|r.", "A click profile is the bindings of ALL six unit frames. Switching takes effect at once (in combat: after combat) -- bindings are set on the |cff66ccffClick casting|r page.")
E("|cffff4040Die Klickprofile sind auf diesem Stand nicht zu haben.|r", "|cffff4040Click profiles are not available in this state.|r")
E("Charakter wählen", "Choose Character")
E("Sprache / Language", "Sprache / Language")
E("Sprache", "Language")
E("Automatisch (Client)", "Automatic (Client)")
E("Deutsch", "Deutsch")
E("English", "English")
E("Die Sprache wechselt nach /reload.", "The language changes after /reload.")
E("Folgt dem Client: Deutsch, Französisch, Spanisch oder Russisch im jeweiligen Client, sonst Englisch.", "Follows the client: German, French, Spanish or Russian on the matching client, English otherwise.")
E("Français", "Français")
E("Español", "Español")
E("Русский", "Русский")
# Gruende aus Kern/Profil und Kern/Klickprofil
E("Standard bleibt", "Standard Stays")
E("Vorlage gibt es nicht", "source does not exist")
E("Vorlage ist leer", "source is empty")
E("aus einer neueren Fassung", "from a newer version")
E("das Preset ist nicht zu lesen", "the preset cannot be read")
E("das aktive Profil bleibt", "the active profile stays")
E("das aktive Profil bleibt -- erst oben ein anderes wählen",
  "the active profile stays -- choose another one above first",
  fr="le profil actif est conservé – choisissez-en d’abord un autre ci-dessus",
  es="se mantiene el perfil activo: elige antes otro arriba",
  ru="активный профиль остается – сначала выберите выше другой")
E("der Speicher ist nicht zu haben", "storage is not available")
E("der eigene Name ist nicht lesbar", "your own name cannot be read")
E("dieser Client kann es nicht", "this client cannot do it")
E("gibt es nicht", "does not exist")
E("gibt es schon", "already exists")
E("kein Name", "no name")
E("kein Preset mitgeliefert", "no preset shipped")
E("keine Daten", "no data")
E("keine Einstellungen", "no settings")
E("keine Zeichenkette", "not a string")
E("keine gültige Kette", "not a valid string")
E("leer", "empty")
E("leerer Name", "empty name")
E("nicht einzuhängen", "cannot be attached")
E("nicht zu entpacken", "cannot be unpacked")
E("nicht zu kodieren", "cannot be encoded")
E("nicht zu lesen", "cannot be read")
E("nicht zu verdichten", "cannot be compressed")
E("nicht zu verpacken", "cannot be packed")
E("zu viele gleichnamige Profile", "too many profiles with that name")
E("wirkt beim nächsten /reload", "takes effect on the next /reload")

# ---------------------------------------------------------------- Klickzauber
E("Taste", "Button")
E("Zauber oder Makro", "Spell or Macro")
E("Zauber", "Spell")
E("Makro", "Macro")
E("Makrotext", "Macro Text")
E("Ziel", "Target")
E("Fokus setzen", "Set Focus")
E("Menü öffnen", "Open Menu")
E("Unterstützen", "Assist")
E("Zeile hinzufügen", "Add Row")
E("entfernen", "remove")
E("Entfernen", "Remove")
E("nicht belegt", "not bound")
E("Neu herstellen", "Restore Defaults")
E("übernehmen von", "copy from")
E("Kennung eintippen", "Type an ID")
E("Nicht im Zauberbuch", "Not in Spellbook")
E("|cff66ccffTaste drücken|r", "|cff66ccffPress a Key|r")
E("|cff808080nichts gewählt|r", "|cff808080nothing chosen|r")
E("Zauber: Liste oder Kennung tippen. |cff66ccff/sana klick|r", "Spell: pick from the list or type an ID. |cff66ccff/sana klick|r")
E("|cffff4040Klick/Klickzauber.lua ist nicht geladen.|r", "|cffff4040Klick/Klickzauber.lua is not loaded.|r")
E("nur was auf Verbündete wirkt", "only what works on allies")
E("das ganze Zauberbuch", "the whole spellbook")
E("Umsch", "Shift")
E("Strg", "Ctrl")
E("Links", "Left")
E("Rechts", "Right")
E("Mitte", "Middle")
E("Taste 4", "Button 4")
E("Taste 5", "Button 5")
E("Rad hoch", "Wheel Up")
E("Rad runter", "Wheel Down")

# ---------------------------------------------------------------- Vererbung
E("eigen", "own")
E("Eckradius des Unitframes", "Unit Frame Corner Radius")
E("Template (Maße und Indikatoren)", "Template (Size and Indicators)")
E("Lebendig: der Erbe hat in dem Bereich keine eigenen Werte, er liest die der Quelle. Wer die Quelle ändert, ändert jeden Erben mit. Auf der Seite des Erben steht \"geerbt von\" in der Ueberschrift, und die Bedienelemente sind gesperrt. |cff66ccff/sana vererbung|r zeigt alle sechs Unitframes auf einmal.", "Live: the heir has no values of its own in that area, it reads those of the source. Changing the source changes every heir. On the heir's page the heading says \"inherited from\" and the controls are locked. |cff66ccff/sana vererbung|r shows all six unit frames at once.")
E("|cffff4040Die Vererbung ist auf diesem Stand nicht zu haben.|r", "|cffff4040Inheritance is not available in this state.|r")

# ---------------------------------------------------------------- Bearbeitungsmodus
E("Unitframes verschieben", "Move Unit Frames")
E("Verschieben an", "Unlock")
E("Verschieben aus", "Lock")
E("Unitframes in die Bildmitte", "Unit Frames to Screen Center")
E("In die Bildmitte", "To Screen Center")
E("|cff66ff66Kein Kampf.|r Die Unitframes lassen sich verschieben -- die blauen Flächen ziehen.", "|cff66ff66Out of combat.|r The unit frames can be moved -- drag the blue areas.")
E("Der Kampfzustand ist nicht zu erfragen.", "The combat state cannot be queried.")
E("Größe und Deckkraft aller Unitframes", "Size and Opacity of All Unit Frames")
E("Deckkraft", "Opacity")
E("Skalierung", "Scale")
E("Gilt für alle Sana-Unitframes, nicht für dieses Fenster. Gelegte Unitframes bleiben liegen; im Kampf wirkt die Skalierung erst danach.", "Applies to all Sana unit frames, not to this window. Placed unit frames stay where they are; in combat the scale takes effect afterwards.")

# ---------------------------------------------------------------- Reichweite
E("Unitframes außerhalb der Reichweite abblenden", "Fade unit frames that are out of range")
E("Deckkraft außerhalb", "Opacity Out of Range")
E("Außerhalb der Reichweite", "Out of Range")
E("Auf 1,00 wird nichts abgeblendet.", "At 1.00 nothing is faded.")
E("Freundlich", "Friendly")
E("Feindlich", "Hostile")
E("Tot", "Dead")
E("Gemessen wird mit", "Measured With")
E("Wählen", "Choose")
E("Vorgabe", "Default")

# ---------------------------------------------------------------- Designer: Kopf, Liste
E("Template", "Template")
E("Breite", "Width")
E("Höhe", "Height")
E("Lupe", "Zoom")
E("Eckradius", "Corner Radius")
E("Eckradius |cffffd100(geerbt)|r", "Corner Radius |cffffd100(Inherited)|r")
E("Anlegen: aus Katalog", "Add: from catalog")
E("Ebene +", "Layer +")
E("Ebene -", "Layer -")
E("Hoch", "Up")
E("Runter", "Down")
E("Probe beenden", "End Test")
E("Probe auf dem Unitframe", "Test on the Unit Frame")
E("Links einen Indikator waehlen -- oder einen in der Vorschau anklicken.", "Choose an indicator on the left -- or click one in the preview.")
E("|cffff4040Kern/Vorlage.lua ist nicht geladen.|r", "|cffff4040Kern/Vorlage.lua is not loaded.|r")
E("|cffff4040Rahmen/Indikator.lua ist nicht geladen.|r", "|cffff4040Rahmen/Indikator.lua is not loaded.|r")

# Katalog
E("Namenstext", "Name Text")
E("Gesundheitstext", "Health Text")
E("Ressourcentext", "Resource Text")
E("Statustext", "Status Text")
E("Statussymbol", "Status Icon")
E("Statusbalken", "Status Bar")
E("Rollensymbol", "Role Icon")
E("Anführersymbol", "Leader Icon")
E("Kampfsymbol", "Combat Icon")
E("Erholt-Symbol", "Resting Icon")
E("Bereitschaft", "Ready Check")
E("Zielmarkierungssymbol", "Raid Target Icon")
E("Zielmarkierungssymbol (Spieler)", "Raid Target Icon (Player)")
E("Zielmarkierungssymbol (Ziel)", "Raid Target Icon (Target)")
E("Stufe und Art", "Level and Type")
E("Elite/Selten", "Elite/Rare")
E("Zielzähler", "Target Counter")
E("Bedrohung", "Threat")
E("Bedrohung (Rand)", "Threat (Border)")
E("Gesundheitswarnung (Rand)", "Low Health Warning (Border)")
E("Warnt unter (%)", "Warn Below (%)")
E("Rahmendicke", "Border Thickness")
E("Wie stark die Linie des Rahmens ist, in Bildpunkten. Ein Zierrahmen bringt seine eigene Stärke mit.", "How thick the line of the border is, in pixels. An ornamental border brings its own thickness.")
E("Gesundheitswarnung", "Low Health Warning")
E("Gesundheitswarnung nicht geladen", "Low health warning not loaded")
E("Bedrohung (Leiste)", "Threat (Bar)")
E("Mouseover (Rand)", "Mouseover (Border)")
E("Mouseover (Fläche)", "Mouseover (Fill)")
E("Buffs", "Buffs")
E("Debuffs", "Debuffs")
E("Bannbare Debuffs", "Dispellable Debuffs")
E("Dauerbuffs", "Long Buffs")
E("Zauberleiste", "Cast Bar")
E("Eintreffende Heilung", "Incoming Heals")
E("Ressourcenleiste", "Resource Bar")
E("Klassenressourcen", "Class Resources")
E("Gesundheitsleiste", "Health Bar")
E("Kopfleiste", "Header Bar")
E("Hintergrund", "Background")
E("Porträt (Charakter)", "Portrait (Character)")
E("Porträt (Klasse)", "Portrait (Class)")
E("Porträt (3D)", "Portrait (3D)")
E("Max. Rang", "Max Rank")
E("höchster Rang", "highest rank")
E("|cffff4040Das Menü öffnet das Spiel nur auf Rechts ohne Zusatztaste.|r", "|cffff4040The game opens the menu only on right-click without a modifier.|r")
# 0.88.0: die sechs Zustandsquellen und die zwei defensiven Aurengruppen
E("Mein Ziel", "My Target")
E("Mein Ziel (Rand)", "My Target (Border)")
E("Mein Ziel (Fläche)", "My Target (Fill)")
E("Andere Phase", "Other Phase")
E("Phasen-Symbol", "Phase Icon")
E("Wiederbelebung", "Resurrection")
E("Wiederbelebungs-Symbol", "Resurrection Icon")
E("Beschwörungs-Symbol", "Summon Icon")
E("PvP-Symbol", "PvP Icon")
E("Gruppennummer", "Group Number")
E("Defensive Cooldowns", "Defensive Cooldowns")
E("Externe Defensive", "External Defensives")
E("Geht zur zuletzt gezeigten Seite oder Lasche zurück.",
  "Returns to the page or tab shown before.",
  fr="Revient à la page ou à l’onglet affiché précédemment.",
  es="Vuelve a la página o pestaña mostrada anteriormente.",
  ru="Возвращает к предыдущей странице или вкладке.")
E("Zurück-Knopf rechts oben im Fenster: führt zur zuletzt gezeigten Seite oder Lasche -- etwa nach einem Sprung aus „Erste Schritte“.",
  'Back button at the top right of the window: returns to the page or tab shown before – for example after jumping from "First Steps".',
  fr="Bouton Retour en haut à droite de la fenêtre : revient à la page ou à l’onglet affiché précédemment – par exemple après un saut depuis « Premiers pas ».",
  es="Botón Atrás arriba a la derecha de la ventana: vuelve a la página o pestaña mostrada anteriormente, por ejemplo tras un salto desde \"Primeros pasos\".",
  ru="Кнопка «Назад» справа вверху окна: возвращает к предыдущей странице или вкладке – например, после перехода из раздела «Первые шаги».")
E("Boss-Debuffs", "Boss Debuffs",
  fr="Affaiblissements de boss", es="Perjuicios de jefe", ru="Дебаффы боссов")
E("Schlachtzugsgruppen (leer = alle)", "Raid Groups (Empty = All)",
  fr="Groupes de raid (vide = tous)", es="Grupos de banda (vacío = todos)",
  ru="Группы рейда (пусто = все)")
E("Zeigt im Schlachtzug nur Mitglieder dieser Gruppen, zum Beispiel 1,2 für die ersten beiden. Leer zeigt alle. In einer 5er-Gruppe gilt das Feld nicht.",
  "In a raid, shows only members of these groups, for example 1,2 for the first two. Empty shows everyone. The field does not apply in a 5-player group.",
  fr="En raid, n’affiche que les membres de ces groupes, par exemple 1,2 pour les deux premiers. Vide : tout le monde. Le champ ne s’applique pas dans un groupe de 5 joueurs.",
  es="En banda, muestra solo a los miembros de estos grupos, por ejemplo 1,2 para los dos primeros. Vacío muestra a todos. El campo no se aplica en un grupo de 5 jugadores.",
  ru="В рейде показывает только участников этих групп, например 1,2 – первых двух. Пустое поле показывает всех. В группе из 5 игроков поле не действует.")
E("Neuer Indikator „Boss-Debuffs“ im Katalog des Designers: zeigt groß, was der Client als Boss-Debuff kennzeichnet.",
  'New indicator "Boss Debuffs" in the designer catalog: shows in large size what the client flags as a boss debuff.',
  fr="Nouvel indicateur « Affaiblissements de boss » dans le catalogue du Concepteur : affiche en grand ce que le client marque comme affaiblissement de boss.",
  es="Nuevo indicador \"Perjuicios de jefe\" en el catálogo del Diseñador: muestra en grande lo que el cliente marca como perjuicio de jefe.",
  ru="Новый индикатор «Дебаффы боссов» в каталоге Конструктора: крупно показывает то, что клиент помечает как дебафф босса.")
E("Eigene Fenster lassen sich auf Schlachtzugsgruppen begrenzen -- Feld „Schlachtzugsgruppen“ auf der Lasche „Eigene Fenster“.",
  'Custom windows can be limited to raid groups – field "Raid Groups" on the "Custom Windows" tab.',
  fr="Les fenêtres personnalisées peuvent être limitées à des groupes de raid – champ « Groupes de raid » dans l’onglet « Mes fenêtres ».",
  es="Las ventanas propias se pueden limitar a grupos de banda: campo \"Grupos de banda\" en la pestaña \"Ventanas propias\".",
  ru="Свои окна можно ограничить группами рейда – поле «Группы рейда» на вкладке «Свои окна».")
E("Portrait", "Portrait")
E("Zielfenster", "Target Frame")
E("Leerer Text", "Empty Text")
E("Fester Text", "Fixed Text")

# Arten, Quellen, Ebenen
E("Text", "Text")
E("Symbol", "Icon")
E("Kasten", "Box")
E("Rahmen", "Border")
E("Auren", "Auras")
E("Fähigkeiten", "Abilities")
E("Ressourcen", "Resources")
E("Name des Charakters", "Character Name")
E("Gesundheit", "Health")
E("Ressource", "Resource")
E("Klassenfarbe", "Class Color")
E("Zustand (tot, offline, AFK ...)", "State (Dead, Offline, AFK ...)")
E("Rolle", "Role")
E("Anführer", "Leader")
E("Im Kampf", "In Combat")
E("Erholt (Gasthaus, Stadt)", "Resting (Inn, City)")
E("Hinter den Leisten", "Behind the Bars")
E("Über den Leisten, unter dem Text", "Above the bars, below the text")
E("Über allem", "Above Everything")

# Reihen
E("Was wird gezeigt", "What Is Shown")
E("Indikator an", "Indicator On")
E("Art", "Type")
E("Inhalt", "Content")
E("Wo", "Where")
E("Punkt", "Anchor")
E("Ebene", "Layer")
E("Größe", "Size")
E("Aussehen", "Appearance")
E("Farbe", "Color")
E("Reaktionsfarbe (NPC)", "Reaction Color (NPC)")
E("Für NPC-Ziele -- ein Gruppenziel hat keine Klasse. Grün, gelb oder rot nach Gesinnung.", "For NPC targets -- a group member's target has no class. Green, yellow or red by reaction.")
E("Texturpfad", "Texture Path")
E("Textur", "Texture")
E("Pfad", "Path")
E("Schrift", "Font")
E("Schriftfarbe", "Font Color")
E("Ausrichtung", "Alignment")
E("Linksbündig", "Left")
E("Zentriert", "Centered")
E("Rechtsbündig", "Right")
E("Einkürzen", "Truncate")
E("Oben", "Top")
E("Unten", "Bottom")
E("Oben links", "Top Left")
E("Oben rechts", "Top Right")
E("Unten links", "Bottom Left")
E("Unten rechts", "Bottom Right")
E("Animation", "Animation")
E("Blinken", "Blink")
E("Pulsieren", "Pulse")
E("Lauflicht", "Running Light")
E("Lauflicht ⇅", "Running Light ⇅")
E("Tempo (%)", "Speed (%)")
E("Im Gleichtakt", "In Sync")
E("Färbt ab Stufe", "Colors from Level")
E("Statusfarbe", "Status Color")
E("1 hohe Bedrohung |cff999999(gelb)|r, 2 tankend |cff999999(orange)|r, 3 sicher tankend |cff999999(rot)|r. Die Farben in Klammern gelten mit \"Statusfarbe\"; ohne sie gilt die \"Farbe\" dieses Indikators.", "1 high threat |cff999999(yellow)|r, 2 tanking |cff999999(orange)|r, 3 securely tanking |cff999999(red)|r. The colors in brackets apply with \"Status color\"; without it this indicator's \"Color\" is used.")
E("Zzz animiert", "Animated Zzz")
E("Form", "Shape")
E("Rund", "Round")
E("Eckig", "Square")
E("Abgerundet", "Rounded")
E("Zoom", "Zoom")
E("Grau wenn tot", "Gray When Dead")
E("Grau wenn offline", "Gray When Offline")
E("Fläche", "Fill")
E("Rand", "Border")
E("Dicke des Randes", "Border Width")
E("Farbe des Randes", "Border Color")
E("Rundung", "Rounding")
E("Schatten", "Shadow")
E("Stärke des Schattens", "Shadow Strength")
E("Glanzkante", "Gloss Edge")
E("Stärke der Glanzkante", "Gloss Edge Strength")
E("Wölbung", "Bevel")
E("Kante", "Edge")
E("Band", "Band")
E("Tal", "Groove")
E("Verlauf", "Gradient")
E("Farbverlauf", "Color Gradient")
E("Stärke", "Strength")
E("Deckkraft (alle vier)", "Opacity (All Four)")
E("Leiste", "Bar")
E("Wirken", "Casting")
E("Kanalisieren", "Channeling")
E("Nicht unterbrechbar", "Not Interruptible")
E("Unterbrechbarkeit zeigen", "Show Interruptibility")
E("Zauberbalken", "Cast Bar")
E("Abklingleiste", "Cooldown Bar")
E("Fortschritt", "Progress")
E("Eigene Heilung", "Own Heals")
E("Fremde Heilung", "Others' Heals")
E("Eigene getrennt färben", "Color Own Heals Separately")
E("Absorption", "Absorb")
E("Schild", "Shield")
E("Schild zeigen", "Show Shield")
E("Schildgitter", "Shield Overlay")
E("Heilabsorption", "Heal Absorb")
E("Heilabsorption zeigen", "Show Heal Absorb")
E("Auf welcher Leiste", "On Which Bar")
E("Hängt an der Gesundheitsleiste -- Lage und Größe folgen ihm.", "Attached to the health bar -- position and size follow it.")
E("der erste", "the first")
E("Verlust", "Loss")
E("Bereich von UnitHealthPercent", "Range of UnitHealthPercent")
E("0 bis 1", "0 to 1")
E("0 bis 100", "0 to 100")
E("Bleibt die Leiste mit Verlauf grün: Bereich auf 0 bis 100. /sana leben misst es.", "If the bar with a gradient stays green: set the range to 0 to 100. /sana leben measures it.")
E("Klassenfarbe (nur Heilung)", "Class Color (Heals Only)")
E("Eigene Farbe", "Own Color")
E("Ohne eigene Farbe färbt der Ressourcentyp. Punkte zeigt nur der eigene Charakter.", "Without a custom color the resource type sets the color. Points are shown only by your own character.")
E("Eigene Balkenfarbe", "Custom Bar Color")
E("Balkenfarbe", "Bar Color")
E("Abstand der Punkte", "Point Spacing")
E("Bufftracker", "Buff Tracker")
E("Zeigt außerhalb des Kampfes, wem in der Gruppe ein Dauerbuff fehlt.", "Shows out of combat who in the group is missing a long buff.")
E("Fehlende Buffs", "Missing Buffs")
E("Bufftracker anzeigen", "Show Buff Tracker")
E("Probegruppe beleben (Leben, Buffs, Fluch, Gift, Tod)", "Bring Test Group to Life (Health, Buffs, Curse, Poison, Death)")
E("Größe von Schrift und Symbolen", "Size of Text and Icons")
E("Buff überwachen", "Track Buff")
E("Buff nicht mehr überwachen", "Stop Tracking Buff")
E("Auswählen", "Select")
E("Überwacht", "Tracked")
E("Dauerbuffs werden außerhalb des Kampfes von selbst gelernt und stehen erst danach in der Liste. Das Fenster lässt sich mit der Maus verschieben. Ein Klick auf das Symbol gibt den Buff dem Nächsten, dem er fehlt. Ohne gewählte Rolle oder Klasse gilt ein Buff für alle.", "Long buffs are learned automatically while out of combat and only then appear in the list. The window can be dragged with the mouse. Clicking the icon casts the buff on the next member missing it. Without a role or class selected, a buff applies to everyone.")
E("Nur für bestimmte Rollen oder Klassen", "Only for Certain Roles or Classes")
E("Buff", "Buff")
E("Rolle oder Klasse an/aus", "Toggle Role or Class")
E("alle", "everyone")
E("Raster (0 = aus)", "Grid (0 = Off)")
E("Einrasten", "Snap to Grid")
E("Fangweite", "Snap Distance")
E("Überwacht (dieser Charakter)", "Tracked (This Character)")
E("Mausrad: Rasten bis zum Auslösen (1 = sofort)", "Mouse Wheel: Notches Until It Fires (1 = Immediately)")
E("Verstecken", "Hide")
E("In der Vorschau verstecken", "Hide in Preview")
E("Indikator", "Indicator")
E("Buff ausblenden", "Hide a Buff")
E("Buff auch von anderen zeigen", "Also Show a Buff from Others")
E("Buff wieder nur von mir zeigen", "Show a Buff Only from Me Again")
E("Ausgeblendeten Buff wieder zeigen", "Show a Hidden Buff Again")
E("Bündig ausrichten", "Align Flush")
E("Zurücknehmen", "Undo")
E("Alle", "Everyone")
E("Katze", "Cat")
E("Bär", "Bear")
E("Eule", "Moonkin")
E("Runde Punkte", "Round Points")
E("Eigene Punktfarbe", "Custom Point Color")
E("Punktfarbe", "Point Color")
E("Senkrecht stapeln", "Stack Vertically")
E("Senkrecht füllen", "Fill Vertically")
E("Punktmaß 0: die Punkte teilen sich Breite und Höhe. Rund: Durchmesser ist die kleinere Kante.", "Point size 0: the points share width and height. Round: the diameter is the shorter edge.")
E("Breite eines Punktes", "Point Width")
E("Höhe eines Punktes", "Point Height")
E("Abstand", "Spacing")
E("Farbe und Texturpfad gelten dem Rückfallbild.", "Color and texture path apply to the fallback image.")

# Auren
E("Anzeige", "Display")
E("Filter", "Filter")
E("Zeit", "Time")
E("Zeit und Stapel", "Time and Stacks")
E("Einfärbung", "Tint")
E("Symbolgröße", "Icon Size")
E("Höchstzahl (0 = alle)", "Maximum (0 = All)")
E("Nur eigene", "Own Only")
E("Nur diese Kennungen", "Only These IDs")
E("Diese Kennungen aus", "Exclude These IDs")
E("Cooldownwischer", "Cooldown Swipe")
E("Laufzeit", "Duration")
E("Laufzeit zeigen", "Show Duration")
E("Stapelzahl", "Stack Count")
E("Dauerbuffs werden außerhalb des Kampfes von selbst gelernt.", "Long buffs are learned automatically while out of combat.")
E("Nur Dauerbuffs (ab 5 Minuten)", "Long Buffs Only (5 Minutes or More)")
E("Unitframe einfärben", "Tint Unit Frame")
E("Blinkdauer", "Blink Duration", fr="Durée du clignotement", es="Duración del parpadeo", ru="Длительность мигания")
E("Blinktiefe", "Blink Depth", fr="Profondeur du clignotement", es="Profundidad del parpadeo", ru="Глубина мигания")
E('Wie lange ein Blinken dauert, hin und zurück, in Zehntelsekunden: 9 sind 0,9 Sekunden. Kleiner blinkt schneller.',
  "How long one blink takes, there and back, in tenths of a second: 9 is 0.9 seconds. Lower blinks faster.",
  fr="Durée d'un clignotement, aller et retour, en dixièmes de seconde\xa0: 9 vaut 0,9 seconde. Plus petit, il clignote plus vite.",
  es="Cuánto dura un parpadeo, ida y vuelta, en décimas de segundo: 9 son 0,9 segundos. Menor parpadea más rápido.",
  ru="Сколько длится одно мигание, туда и обратно, в десятых долях секунды: 9 — это 0,9 секунды. Меньше — мигает быстрее.")
E('Wie weit das Symbol beim Blinken verblasst, in Prozent: bei 85 bleibt es zu 15 % sichtbar, bei 100 verschwindet es jedes Mal ganz.',
  "How far the icon fades while blinking, in percent: at 85 it stays 15% visible, at 100 it disappears completely each time.",
  fr="À quel point l'icône s'estompe en clignotant, en pour cent\xa0: à 85 elle reste visible à 15\xa0%, à 100 elle disparaît entièrement à chaque fois.",
  es="Cuánto se desvanece el icono al parpadear, en porcentaje: con 85 queda visible al 15 %, con 100 desaparece del todo cada vez.",
  ru="Насколько значок бледнеет при мигании, в процентах: при 85 он остаётся видимым на 15 %, при 100 каждый раз исчезает полностью.")
E("Symbol blinkt", "Blinking Icon", fr="Icône clignotante", es="Icono parpadeante", ru="Мигающий значок")
E("Lässt das Symbol blinken, solange ein entfernbarer Debuff anliegt. Im Designer nicht zu sehen: die Animation spielt das Spiel selbst, sobald ein Debuff da ist.",
  "Makes the icon blink while a dispellable debuff is present. Not visible in the designer: the game itself plays the animation once a debuff is there.",
  fr="Fait clignoter l'icône tant qu'un affaiblissement dissipable est présent. Invisible dans le concepteur\xa0: le jeu joue lui-même l'animation dès qu'un affaiblissement est là.",
  es="Hace parpadear el icono mientras haya un perjuicio disipable. No se ve en el diseñador: el propio juego reproduce la animación en cuanto hay un perjuicio.",
  ru="Значок мигает, пока есть снимаемый дебафф. В конструкторе не видно: анимацию проигрывает сама игра, как только появляется дебафф.")
E("Artfarbe gewinnt. |cff66ccff/sana dispel|r", "The dispel type color wins. |cff66ccff/sana dispel|r")
E("Magie", "Magic")
E("Fluch", "Curse")
E("Krankheit", "Disease")
E("Gift", "Poison")
E("Blutung", "Bleed")
E("Raserei", "Enrage")
E("Beruf", "Profession")
E("Seite", "Side")

# Texturen
E("Glatt", "Smooth")
E("Sanft", "Soft")
E("Glas", "Glass")
E("Matt", "Matte")
E("Stahl", "Steel")
E("Glut", "Ember")
E("Streifen", "Stripes")
E("Rippen", "Ribs")
E("Darstellung", "Display")
E("Farbe der Darstellung", "Display Color")
E("Zaubersymbol", "Spell Icon")
E("Farbfläche", "Color Area")
E("Farbverlauf", "Color Gradient")
E("Quadrat", "Square")
E("Kreis", "Circle")
E("Raute", "Diamond")
E("Dreieck", "Triangle")
E("Stern", "Star")
E("Laufzeit-Balken", "Duration Bar")
E("Buff (Farbform)", "Buff (Color Shape)")
E("Eigene Zauber stehen vorn, jeder in seiner Form und Farbe.", "Custom spells come first, each in its own shape and color.")
E("Übrige Buffs", "Other Buffs")
E("Übrige Buffs zeigen", "Show Other Buffs")
E("Buff suchen", "Search Buffs")
# ---------------------------------------------------------------- 0.120.0: Dauer, Update-Hinweis, Erste Schritte
E("Dauer zeigen", "Show Duration")
E("Hängt an „Tot“, „Geist“, „Offline“ und „AFK“ die Zeit an, die der Zustand schon gilt. Gezählt wird ab dem Moment, in dem Sana ihn zuerst sieht -- nach einem /reload also von vorn.", "Appends to \"Dead\", \"Ghost\", \"Offline\" and \"AFK\" how long the state has lasted. Counting starts at the moment Sana first sees it -- so it restarts after a /reload.")
E("Neue Version", "New Version")
E("Auf neuere Version hinweisen", "Notify About Newer Versions")
E("Meldet beim Anmelden im Chat, wenn ein anderer Spieler in Gilde oder Gruppe eine neuere Version hat. Wer allein spielt, erfährt auf diesem Weg nichts.", "Reports in chat at login when another player in your guild or group has a newer version. If you play alone you learn nothing this way.")
E("Erste Schritte", "First Steps")
E("Typische Aufgaben, Schritt für Schritt.", "Typical tasks, step by step.")
E("Einstieg", "Getting Started")
E("Unitframes an ihren Platz ziehen", "Moving Unit Frames into Place")
E("Ohne Gruppe einrichten", "Setting Up Without a Group")
E("Größe ändern", "Changing the Size")
E("Blizzards Unitframes ausblenden", "Hiding Blizzard's Unit Frames")
E("Was tut diese Einstellung?", "What Does This Setting Do?")
E("Seite „Bearbeitungsmodus“ öffnen und „Verschieben an“ drücken. Die blauen Flächen mit der Maus ziehen, danach „Verschieben aus“. Schneller: Rechtsklick auf den Knopf an der Minimap. Das geht nur außerhalb des Kampfes.", "Open the \"Edit Mode\" page and press \"Unlock\". Drag the blue areas with the mouse, then press \"Lock\". Quicker: right-click the minimap button. This only works outside of combat.")
E("Auf der Seite „Bearbeitungsmodus“ bei „Gruppe zur Probe“ eine Größe wählen: es erscheinen so viele Platzhalter. „Probegruppe beleben“ lässt Gesundheit, Buffs und Debuffs laufen, damit die Indikatoren etwas zeigen.", "On the \"Edit Mode\" page pick a size under \"Test Group\": that many placeholders appear. \"Bring Test Group to Life\" lets health, buffs and debuffs run so the indicators have something to show.")
E("Seite „Unitframes“, Lasche „Skalierung“: der oberste Regler vergrößert alle Unitframes gemeinsam, die übrigen je eines. Breite und Höhe eines einzelnen Unitframes stehen im Designer in der linken Spalte.", "\"Unit Frames\" page, \"Scale\" tab: the top slider enlarges all unit frames together, the others one each. Width and height of a single unit frame are in the designer's left column.")
E("Auf der Seite „Unitframes“ steht neben jedem Unitframe von Sana der Haken „Blizzards Unitframe aus“.", "On the \"Unit Frames\" page each of Sana's unit frames has a \"Hide Blizzard's Unit Frame\" tick next to it.")
E("Hinter fast jeder Beschriftung steht ein kleines i. Mit der Maus darauf erscheint eine kurze Erklärung. Abschalten lassen sich die Symbole auf der Seite „Einstellungen“.", "Behind almost every label there is a small i. Hover it for a short explanation. The icons can be turned off on the \"Settings\" page.")
E("Designer", "Designer")
E("Einen Indikator hinzufügen", "Adding an Indicator")
E("Einen Indikator ausblenden oder entfernen", "Hiding or Removing an Indicator")
E("Ein Unitframe sieht aus wie ein anderes", "Making One Unit Frame Look Like Another")
E("Im Designer oben das Template wählen, etwa „Gruppe“. Dann links „Anlegen: aus Katalog“ öffnen und einen Eintrag wählen. Er erscheint in der Vorschau und lässt sich dort mit der Maus an seinen Platz ziehen; rechts stehen seine Einstellungen.", "In the designer pick the template at the top, for example \"Group\". Then open \"Add: from catalog\" on the left and pick an entry. It appears in the preview, where you can drag it into place with the mouse; its settings are on the right.")
E("„Indikator an“ abhaken blendet ihn aus und behält seine Einstellungen. „Entfernen“ in der linken Spalte löscht ihn aus dem Template.", "Unticking \"Indicator On\" hides it and keeps its settings. \"Remove\" in the left column deletes it from the template.")
E("Auf der Seite „Vererbung“ das Unitframe wählen und bei „Template“ das Vorbild einstellen. Es übernimmt dann Maße und Indikatoren und folgt jeder Änderung. „eigen“ löst die Verbindung wieder.", "On the \"Inheritance\" page pick the unit frame and set the model under \"Template\". It then takes over sizes and indicators and follows every change. \"own\" detaches it again.")
E("Buffs und Debuffs", "Buffs and Debuffs")
E("Eigene HoTs als farbige Formen", "Your Own HoTs as Colored Shapes")
E("Einen störenden Buff ausblenden", "Hiding an Unwanted Buff")
E("Sehen, wem ein Dauerbuff fehlt", "Seeing Who Lacks a Long-Term Buff")
E("Bannbares deutlich zeigen", "Making Dispellable Debuffs Stand Out")
E("Sehen, wie lange jemand tot oder offline ist", "Seeing How Long Someone Has Been Dead or Offline")
E("Am Indikator „Buffs“ auf der Lasche „Filter“ unter „Buff ausblenden“ den Buff wählen. Die Liste zeigt, was Sana schon gesehen hat; „Buff suchen“ kürzt sie.", "On the \"Buffs\" indicator, \"Filter\" tab, choose the buff under \"Hide a Buff\". The list shows what Sana has already seen; \"Search Buffs\" shortens it.")
E("Seite „Allgemein“, Lasche „Bufftracker“: unter „Buff überwachen“ die Buffs wählen. Außerhalb des Kampfes zeigt ein kleines Fenster, wem einer fehlt.", "\"General\" page, \"Buff Tracker\" tab: choose the buffs under \"Track Buff\". Outside of combat a small window shows who lacks one.")
E("Der Indikator „Bannbare Debuffs“ zeigt, was du entfernen kannst. Mit „Unitframe einfärben“ färbt sich zusätzlich das ganze Unitframe in der Farbe der Art.", "The \"Dispellable Debuffs\" indicator shows what you can remove. With \"Tint Unit Frame\" the whole unit frame is also tinted in the type's color.")
E("Im Designer den Indikator „Statustext“ wählen und „Dauer zeigen“ anhaken. Gezählt wird ab dem Moment, in dem Sana den Zustand zuerst sieht.", "In the designer pick the \"Status Text\" indicator and tick \"Show Duration\". Counting starts at the moment Sana first sees the state.")
E("Klickzauber", "Click Casting")
E("Einen Zauber auf einen Klick legen", "Binding a Spell to a Click")
E("Dieselbe Belegung auf mehreren Unitframes", "The Same Bindings on Several Unit Frames")
E("Wiederbeleben per Klick", "Resurrecting with a Click")
E("Auf der Seite „Klickzauber“ das Unitframe wählen und „Zeile hinzufügen“ drücken. In der Zeile die Taste, die Art und den Zauber wählen. Mit „Max. Rang“ wirkt immer der höchste Rang.", "On the \"Click Casting\" page pick the unit frame and press \"Add Row\". In the row choose the key, the kind and the spell. With \"Max Rank\" the highest rank is always cast.")
E("Auf der Seite „Vererbung“ das Unitframe wählen und bei „Klickzauber“ einstellen, von welchem es die Belegung übernimmt. Tanks und Begleiter tun das von Anfang an mit der Gruppe.", "On the \"Inheritance\" page pick the unit frame and set under \"Click Casting\" which one it takes its bindings from. Tanks and pets do so with the group from the start.")
E("Eine eigene Zeile mit dem Wiederbelebungszauber anlegen und „Tote“ anhaken: sie wirkt dann auf tote Einheiten, und dieselbe Taste kann für Lebende einen Heilzauber tragen.", "Create a separate row with the resurrection spell and tick \"Dead\": it then works on dead units, and the same key can carry a healing spell for the living.")
E("Schlachtzug", "Raid")
E("Den Schlachtzug nach Gruppen ordnen", "Arranging the Raid by Groups")
E("Kleinere Unitframes im großen Schlachtzug", "Smaller Unit Frames in a Large Raid")
E("Tanks und Begleiter in eigenen Fenstern", "Tanks and Pets in Their Own Windows")
E("Ein eigenes Fenster, etwa zum Entfluchen", "A Custom Window, e.g. for Decursing")
E("Seite „Allgemein“, Lasche „Eigene Fenster“: einen Namen eintragen und „Fenster anlegen“ drücken. „Wer darin steht“ wählt alle, Tanks, Heiler oder Schadensklassen; das Fenster hat ein eigenes Template im Designer und dieselbe Klickbelegung wie die Gruppe.", "\"General\" page, \"Custom Windows\" tab: enter a name and press \"Create Window\". \"Who Is Shown\" picks everyone, tanks, healers or damage dealers; the window has its own template in the designer and the same click bindings as the group.")
E("Bosse in eigenen Unitframes", "Bosses in Their Own Unit Frames")
E("Seite „Unitframes“, Lasche „Bosse“: „Bosse zeigen“ anhaken. Bis zu fünf Bosse stehen an festen Plätzen; ihr Template „Bosse“ erbt anfangs alles vom Ziel.", "\"Unit Frames\" page, \"Bosses\" tab: check \"Show Bosses\". Up to five bosses stand in fixed slots; their template \"Bosses\" initially inherits everything from the target.")
E("Ein eigenes Fenster auf einem anderen Charakter", "A Custom Window on Another Character")
E("Eigene Fenster gehören zum Profil. Auf der Lasche „Eigene Fenster“ zeigt „Aus einem anderen Profil“ die Fenster deiner anderen Charaktere; „Fenster holen“ legt eine unabhängige Kopie in dieses Profil.", "Custom windows belong to the profile. On the \"Custom Windows\" tab, \"From Another Profile\" lists the windows of your other characters; \"Fetch Window\" puts an independent copy into this profile.")
E("Seite „Allgemein“, Lasche „Schlachtzug“: der Haken „Titelleisten“ setzt über jede Gruppe ihren Titel und ordnet die Mitglieder nach ihrer echten Gruppe.", "\"General\" page, \"Raid\" tab: the title bars tick puts a title above each group and arranges the members by their real group.")
E("Auf derselben Lasche „Eigenes Profil bis 25“ oder „bis 40“ anhaken. Danach im Designer bei „Template“ den Eintrag „Gruppe (bis 25)“ wählen und Maße und Indikatoren für diese Größe einrichten.", "On the same tab tick \"Own Profile (Max 25)\" or \"(Max 40)\". Then pick the entry \"Group (up to 25)\" under \"Template\" in the designer and set sizes and indicators for that size.")
E("Seite „Allgemein“, Laschen „Tanks“ und „Begleiter“: jeweils der erste Haken schaltet das Fenster ein. Verschoben werden sie wie die Gruppe.", "\"General\" page, \"Tanks\" and \"Pets\" tabs: the first tick on each turns the window on. They are moved like the group.")
E("Profile", "Profiles")
E("Einstellungen sichern oder weitergeben", "Saving or Sharing Settings")
E("Ein zweiter Charakter, andere Einstellungen", "A Second Character, Different Settings")
E("Seite „Profile“: „Exportieren“ erzeugt einen Text, den du sichern oder jemandem schicken kannst; „Importieren“ liest ihn wieder ein.", "\"Profiles\" page: \"Export\" creates a text you can save or send to someone; \"Import\" reads it back in.")
E("Auf der Seite „Profile“ mit „Neu“ oder „Kopie des aktiven“ ein Profil anlegen und unter „Aktiv“ wählen. Die Klickbelegung hat ihre eigene Lasche und ihr eigenes Profil je Charakter.", "On the \"Profiles\" page create a profile with \"New\" or \"Copy of Active\" and select it under \"Active\". Click bindings have their own tab and their own profile per character.")
# ---------------------------------------------------------------- Hilfetexte der uebrigen Seiten (0.119.1)
E("Die Schriftart des Textes. „Wählen“ öffnet eine Liste mit Vorschau; ohne Auswahl gilt die Schrift des Spiels.", "The font of the text. \"Choose\" opens a list with preview; without a selection the game's font applies.")
E("Nach so vielen Unitframes beginnt eine neue Reihe oder Spalte.", "After this many unit frames a new row or column begins.")
E("Stellt die Unitframes eines Blocks untereinander statt nebeneinander.", "Places the unit frames of a block one below the other instead of side by side.")
E("Der Zwischenraum zwischen zwei Unitframes nebeneinander, in Bildpunkten.", "The gap between two unit frames side by side, in pixels.")
E("Der Zwischenraum zwischen zwei Unitframes untereinander, in Bildpunkten.", "The gap between two unit frames one below the other, in pixels.")
E("Ordnet die Gruppe nach Rolle in der Reihenfolge darunter. Umgeordnet wird nur außerhalb des Kampfes.", "Sorts the group by role in the order below. Reordering only happens outside of combat.")
E("Hängt an jedes Unitframe der Gruppe ein kleines zweites, das zeigt, wen dieses Mitglied im Ziel hat.", "Attaches a small second frame to each group unit frame showing whom that member is targeting.")
E("An welcher Seite des Unitframes das Ziel des Mitglieds hängt.", "On which side of the unit frame the member's target is attached.")
E("Verschiebt das Ziel des Mitglieds waagerecht, in Bildpunkten.", "Moves the member's target horizontally, in pixels.")
E("Verschiebt das Ziel des Mitglieds senkrecht, in Bildpunkten.", "Moves the member's target vertically, in pixels.")
E("Setzt über jede Schlachtzugsgruppe einen Titel und ordnet die Mitglieder nach ihrer echten Gruppe. Leere Gruppen fallen weg.", "Puts a title above each raid group and arranges the members by their real group. Empty groups are left out.")
E("Gibt Gruppen mit bis zu 10 Mitgliedern ein eigenes Aussehen und Raster. Es beginnt als Kopie und wird im Designer unter „Gruppe (bis 10)“ gestaltet.", "Gives groups of up to 10 members their own look and grid. It starts as a copy and is designed in the designer under \"Group (up to 10)\".")
E("Gibt Gruppen mit bis zu 25 Mitgliedern ein eigenes Aussehen und Raster. Es beginnt als Kopie und wird im Designer unter „Gruppe (bis 25)“ gestaltet.", "Gives groups of up to 25 members their own look and grid. It starts as a copy and is designed in the designer under \"Group (up to 25)\".")
E("Gibt Gruppen mit bis zu 40 Mitgliedern ein eigenes Aussehen und Raster. Es beginnt als Kopie und wird im Designer unter „Gruppe (bis 40)“ gestaltet.", "Gives groups of up to 40 members their own look and grid. It starts as a copy and is designed in the designer under \"Group (up to 40)\".")
E("Führt die Begleiter aller Gruppenmitglieder in einem eigenen, verschiebbaren Fenster.", "Lists the pets of all group members in a movable window of their own.")
E("Stapelt die Begleiter senkrecht. Ohne Haken stehen sie nebeneinander.", "Stacks the pets vertically. Without the tick they stand side by side.")
E("Zeigt das Fenster in der 5er-Gruppe.", "Shows the window in 5-player groups.")
E("Zeigt das Fenster im Schlachtzug.", "Shows the window in raids.")
E("Nach so vielen Begleitern beginnt eine neue Reihe oder Spalte.", "After this many pets a new row or column begins.")
E("Der Zwischenraum zwischen zwei Begleitern, in Bildpunkten.", "The gap between two pets, in pixels.")
E("Zeigt außerhalb des Kampfes ein kleines Fenster mit allen, denen ein überwachter Dauerbuff fehlt.", "Shows a small window outside of combat listing everyone who lacks a watched long-term buff.")
E("Nimmt einen Dauerbuff in die Überwachung auf. Die Liste zeigt Buffs, die Sana schon gesehen hat.", "Adds a long-term buff to the watch list. The list shows buffs Sana has already seen.")
E("Nimmt einen Buff wieder aus der Überwachung.", "Removes a buff from the watch list.")
E("Wählt einen überwachten Buff, um daneben einzugrenzen, für wen er gilt.", "Selects a watched buff so you can limit next to it whom it applies to.")
E("Grenzt den gewählten Buff auf Rollen oder Klassen ein, etwa Intelligenz nur für Manaklassen. „Nur ich selbst“ ist für Buffs, die nur auf dich selbst gehen. Ohne Auswahl gilt er für alle.", "Limits the selected buff to roles or classes, for example intellect only for mana classes. \"Only Myself\" is for buffs that can only be cast on yourself. Without a selection it applies to everyone.")
E("Wie groß das Fenster des Bufftrackers zeichnet.", "How large the buff tracker window is drawn.")
E("Macht Unitframes durchsichtiger, deren Einheit außerhalb der Reichweite deines Messzaubers steht.", "Makes unit frames more transparent when their unit is out of range of your measuring spell.")
E("Wie deckend ein Unitframe außerhalb der Reichweite bleibt. 1,00 heißt: nicht abblenden.", "How opaque a unit frame stays when out of range. 1.00 means: do not fade.")
E("Der Zauber, mit dem die Reichweite zu Verbündeten gemessen wird. „Vorgabe“ nimmt den üblichen Zauber deiner Klasse.", "The spell used to measure range to allies. \"Default\" uses your class's usual spell.")
E("Der Zauber, mit dem die Reichweite zu Gegnern gemessen wird, etwa beim Ziel oder Fokus.", "The spell used to measure range to enemies, for example for target or focus.")
E("Der Zauber, mit dem die Reichweite zu Begleitern gemessen wird.", "The spell used to measure range to pets.")
E("Der Zauber, mit dem die Reichweite zu Toten gemessen wird. Ein Heilzauber misst dort nicht, eine Wiederbelebung schon.", "The spell used to measure range to the dead. A healing spell does not measure there, a resurrection does.")
E("Vergrößert oder verkleinert alle Unitframes von Sana gemeinsam.", "Enlarges or shrinks all of Sana's unit frames together.")
E("Wie deckend alle Unitframes von Sana gezeichnet werden.", "How opaque all of Sana's unit frames are drawn.")
E("Zeigt eine Gruppe dieser Größe aus Platzhaltern, um Lage, Raster und Maße ohne echte Gruppe einzurichten.", "Shows a group of this size made of placeholders, so you can set up position, grid and sizes without a real group.")
E("Lässt in der Probegruppe Gesundheit, Buffs und Debuffs laufen, damit die Indikatoren etwas zu zeigen haben.", "Animates health, buffs and debuffs in the preview group so the indicators have something to show.")
E("Zeigt den Knopf an der Minimap, der dieses Fenster öffnet.", "Shows the minimap button that opens this window.")
E("Für welches Unitframe die Belegung darunter gilt. Erbt es seine Klickzauber von einem anderen Unitframe, ist die Belegung gesperrt und dort zu ändern.", "Which unit frame the bindings below apply to. If it inherits its click casting from another unit frame, the bindings are locked and must be changed there.")
E("Der Zauber wirkt auf tote statt auf lebende Einheiten -- für Wiederbelebungen.", "The spell is cast on dead instead of living units -- for resurrections.")
E("Wirkt immer den höchsten Rang, den du kennst, auch nach dem Lernen eines neuen.", "Always casts the highest rank you know, even after learning a new one.")
E("Wie weit das Mausrad drehen muss, bevor eine Mausrad-Belegung auslöst. Mehr als 1 schützt vor versehentlichem Drehen.", "How far the mouse wheel must turn before a wheel binding fires. More than 1 protects against accidental scrolling.")
E("Der Einstellungssatz, den dieser Charakter benutzt. Ein Wechsel stellt alle Unitframes um.", "The settings profile this character uses. Switching changes all unit frames.")
E("Die Sprache dieses Fensters und der Meldungen, für alle Charaktere. Ein Wechsel gilt sofort.", "The language of this window and of the messages, for all characters. A change applies immediately.")
E("Die Klickbelegung, die dieser Charakter benutzt.", "The click binding set this character uses.")
E("Zeigt Sanas Unitframe für diese Einheit. Ohne Haken gibt es dort keines von Sana.", "Shows Sana's unit frame for this unit. Without the tick there is none from Sana.")
E("Blendet das Unitframe des Spiels für diese Einheit aus, damit es nicht doppelt dasteht.", "Hides the game's own unit frame for this unit so it does not appear twice.")
E("Für welches Unitframe die Vererbung darunter gilt.", "Which unit frame the inheritance below applies to.")
E("Von welchem Unitframe Maße und Indikatoren übernommen werden. „eigen“ heißt: dieses Unitframe hat seine eigene Vorlage.", "Which unit frame sizes and indicators are taken from. \"own\" means: this unit frame has its own template.")
E("Von welchem Unitframe die Klickbelegung übernommen wird. „eigen“ heißt: eigene Belegung.", "Which unit frame the click bindings are taken from. \"own\" means: its own bindings.")
E("Von welchem Unitframe die Eckenrundung übernommen wird.", "Which unit frame the corner rounding is taken from.")
# ---------------------------------------------------------------- Seite Allgemein (0.119.0)
E("Allgemein", "General")
E("Gruppe und Schlachtzug, die Fenster für Tanks und Begleiter, Bufftracker und Reichweite.", "Group and raid, the windows for tanks and pets, buff tracker and range.")
E("|cffff4040Diese Lasche ließ sich nicht aufbauen.|r", "|cffff4040This tab could not be built.|r")
# ---------------------------------------------------------------- Eigene Fenster (0.130.0)
E("Eigene Fenster", "Custom Windows")
E("Neues Fenster", "New Window")
E("Vorhandene Fenster", "Existing Windows")
E("Name für ein neues Fenster", "Name for a New Window")
E("Anfangen mit", "Start With")
E("Kopie der Gruppe", "Copy of the Group")
E("Nur der Name", "Name Only")
E("Fenster anlegen", "Create Window")
E("Fenster", "Window")
E("Name des Fensters", "Window Name")
E("Fenster löschen", "Delete Window")
E("Fenster zeigen", "Show Window")
E("Wer darin steht", "Who Is Shown")
E("Alle Mitglieder", "All Members")
E("Nur Tanks", "Tanks Only")
E("Nur Heiler", "Healers Only")
E("Nur Schadensklassen", "Damage Dealers Only")
E("Fenster im Schlachtzug", "Window in Raids")
E("Fenster in der 5er-Gruppe", "Window in 5-Player Groups")
E("Fenster auch allein", "Window When Solo")
E("Aus einem anderen Profil", "From Another Profile")
E("Fenster holen", "Fetch Window")
E('Ordnet die Mitglieder des Fensters nach Rolle. Die Reihenfolge der Rollen ist die der Gruppe (Lasche „Gruppe“). Umgeordnet wird nur außerhalb des Kampfes.',
  'Sorts the members of the window by role. The order of the roles is that of the group ("Group" tab). Reordering happens only out of combat.',
  fr="Trie les membres de la fenêtre par rôle. L’ordre des rôles est celui du groupe (onglet « Groupe »). Le tri n’a lieu qu’hors combat.",
  es="Ordena a los miembros de la ventana por función. El orden de las funciones es el del grupo (pestaña \"Grupo\"). Solo se reordena fuera de combate.",
  ru="Сортирует участников окна по роли. Порядок ролей тот же, что у группы (вкладка «Группа»). Перестановка происходит только вне боя.")
E('Eigene Fenster lassen sich nach Rollen sortieren -- Haken „Nach Rollen sortieren“ auf der Lasche „Eigene Fenster“.',
  'Custom windows can be sorted by role – check "Sort by Role" on the "Custom Windows" tab.',
  fr="Les fenêtres personnalisées peuvent être triées par rôle – cochez « Trier par rôle » dans l’onglet « Mes fenêtres ».",
  es="Las ventanas propias se pueden ordenar por función: marca \"Ordenar por función\" en la pestaña \"Ventanas propias\".",
  ru="Свои окна можно сортировать по роли – флажок «Сортировать по роли» на вкладке «Свои окна».")
E("Grün ab (% Mana)", "Green From (% Mana)",
  fr='Vert à partir de (% mana)', es='Verde desde (% maná)', ru='Зеленый от (% маны)')
E("Gelb ab (% Mana)", "Yellow From (% Mana)",
  fr='Jaune à partir de (% mana)', es='Amarillo desde (% maná)', ru='Желтый от (% маны)')
E("Ab diesem Manaanteil ist die Ampel grün.", "From this share of mana the light is green.",
  fr='À partir de cette part de mana, le voyant est vert.', es='A partir de esta proporción de maná, el semáforo está en verde.', ru='Начиная с этой доли маны индикатор зеленый.')
E("Ab diesem Manaanteil ist die Ampel gelb, darunter rot. Liegt immer unter der Grenze für Grün.",
  "From this share of mana the light is yellow, below it red. Always lies below the limit for green.",
  fr='À partir de cette part de mana, le voyant est jaune, rouge en dessous. Toujours inférieur au seuil du vert.',
  es='A partir de esta proporción de maná, el semáforo está en amarillo; por debajo, en rojo. Siempre queda por debajo del límite del verde.',
  ru='Начиная с этой доли маны индикатор желтый, ниже – красный. Всегда ниже порога зеленого.')
E("Die Grenzen der Manaampel sind einstellbar: im Designer „Grün ab“ und „Gelb ab“.",
  "The limits of the mana light are adjustable: \"Green From\" and \"Yellow From\" in the designer.",
  fr='Les seuils du voyant de mana sont réglables\xa0: «\xa0Vert à partir de\xa0» et «\xa0Jaune à partir de\xa0» dans le Concepteur.',
  es='Los límites del semáforo de maná son ajustables: "Verde desde" y "Amarillo desde" en el Diseñador.',
  ru='Пороги индикатора маны настраиваются: «Зеленый от» и «Желтый от» в Конструкторе.')
E("Manaampel (Heiler)", "Mana Light (Healers)",
  fr='Voyant de mana (soigneurs)', es='Semáforo de maná (sanadores)', ru='Индикатор маны (лекари)')
E("Heilermana", "Healer Mana",
  fr='Mana des soigneurs', es='Maná de sanadores', ru='Мана лекарей')
E('Neu: der Indikator „Manaampel (Heiler)“ im Designer -- grün ab 80 %, gelb ab 30 %, darunter rot. Für Tanks, die das Mana ihrer Heiler im Blick behalten wollen.',
  'New: the "Mana Light (Healers)" indicator in the designer – green from 80 %, yellow from 30 %, red below. For tanks who want to keep an eye on their healers\' mana.',
  fr='Nouveau\xa0: l’indicateur «\xa0Voyant de mana (soigneurs)\xa0» dans le Concepteur – vert à partir de 80\xa0%, jaune à partir de 30\xa0%, rouge en dessous. Pour les tanks qui veulent garder un œil sur le mana de leurs soigneurs.',
  es='Novedad: el indicador "Semáforo de maná (sanadores)" en el Diseñador: verde desde el 80 %, amarillo desde el 30 %, rojo por debajo. Para tanques que quieren vigilar el maná de sus sanadores.',
  ru='Новое: индикатор «Индикатор маны (лекари)» в Конструкторе – зеленый от 80 %, желтый от 30 %, ниже красный. Для танков, которые хотят следить за маной своих лекарей.')
E('Als eigen übernehmen', "Keep as Own",
  fr='Rendre indépendant', es='Conservar como propio', ru='Сохранить как свое')
E('„Als eigen übernehmen“ löst die Vererbung und behält die geerbten Werte als eigene: so wird aus einer Grundeinstellung ein Unitframe, das du einzeln weiterbearbeitest. Die bisherigen eigenen Werte gehen dabei verloren. „eigen“ in der Auswahl löst nur.',
  '"Keep as Own" ends the inheritance and keeps the inherited values as the frame\'s own: a base setup becomes a unit frame you go on editing by itself. Its previous own values are lost. "own" in the list only ends the inheritance.',
  fr='«\xa0Rendre indépendant\xa0» met fin à l’héritage et conserve les valeurs héritées comme valeurs propres\xa0: une configuration de base devient un cadre d’unité que vous modifiez ensuite séparément. Ses anciennes valeurs propres sont perdues. «\xa0indépendant\xa0» dans la liste met seulement fin à l’héritage.',
  es='"Conservar como propio" termina la herencia y conserva los valores heredados como propios: así una configuración base se convierte en un marco de unidad que sigues editando por separado. Sus valores propios anteriores se pierden. "propio" en la lista solo termina la herencia.',
  ru='«Сохранить как свое» отменяет наследование и оставляет унаследованные значения как собственные: так из базовой настройки получается рамка, которую вы дальше настраиваете отдельно. Прежние собственные значения при этом теряются. «свое» в списке только отменяет наследование.')
E('Neu auf der Seite „Vererbung“: „Als eigen übernehmen“ löst die Vererbung und behält die geerbten Werte -- eine Grundeinstellung einrichten, dann einzelne Unitframes anpassen.',
  'New on the "Inheritance" page: "Keep as Own" ends the inheritance and keeps the inherited values – set up a base configuration, then adjust individual unit frames.',
  fr='Nouveau sur la page «\xa0Héritage\xa0»\xa0: «\xa0Rendre indépendant\xa0» met fin à l’héritage et conserve les valeurs héritées – réglez une configuration de base, puis ajustez chaque cadre d’unité.',
  es='Novedad en la página "Herencia": "Conservar como propio" termina la herencia y conserva los valores heredados; configura una base y luego ajusta cada marco de unidad.',
  ru='Новое в разделе «Наследование»: «Сохранить как свое» отменяет наследование и оставляет унаследованные значения – настройте базовую конфигурацию, затем правьте отдельные рамки.')
E("Neu: Französisch, Spanisch und Russisch. Die Sprache folgt dem Client; von Hand wählbar auf der Seite „Profile“.",
  "New: French, Spanish and Russian. The language follows the client; you can also choose by hand on the \"Profiles\" page.",
  fr="Nouveau\u00a0: français, espagnol et russe. La langue suit le client\u00a0; choix manuel possible sur la page «\u00a0Profils\u00a0».",
  es="Novedad: francés, español y ruso. El idioma sigue al cliente; también puedes elegir a mano en la página \"Perfiles\".",
  ru="Новое: французский, испанский и русский языки. Язык выбирается по клиенту; вручную язык выбирается в разделе «Профили».")
E("Die Sprache wechselt sofort, ohne /reload -- Seite „Profile“, Auswahl „Sprache“.", "The language switches immediately, without /reload – \"Profiles\" page, \"Language\" selection.")
E("ZielDesZiels", "Target of Target")
E("Die Seite „Klickzauber“ ist kompakter: deutlich mehr Belegungen passen ohne Rollen ins Fenster.", "The \"Click Casting\" page is more compact: many more bindings fit into the window without scrolling.")
E("Komfort: + und - an den Reglern laufen weiter, solange die Maustaste gedrückt bleibt.", "Comfort: + and - on the sliders keep running while the mouse button is held down.")
E("Eingabefelder übernehmen den Text auch beim Verlassen des Feldes, nicht nur mit Enter. Escape verwirft weiterhin.", "Input fields now also apply the text when you leave the field, not only on Enter. Escape still discards.")
E("Willkommen", "Welcome")
E("Was ist neu", "What's New")
E("Schließen", "Close")
E("Nach einem Update zeigen, was neu ist", "Show What's New After an Update")
E("Zeigt nach einem Update einmal ein Fenster mit den wichtigsten Änderungen. Der Knopf daneben zeigt es jederzeit.", "After an update, shows a window with the most important changes once. The button next to it shows it at any time.")
E("Schön, dass du da bist. Deine Unitframes stehen schon; das Wichtigste für den Anfang:", "Good to have you here. Your unit frames are already in place; the essentials to get started:")
E("Einstellungen öffnen: /sana oder ein Linksklick auf den Knopf an der Minimap.", "Open the settings: /sana or a left click on the minimap button.")
E("Unitframes verschieben: ein Rechtsklick auf den Knopf an der Minimap schaltet das Verschieben ein und aus.", "Move unit frames: a right click on the minimap button turns moving on and off.")
E("Aussehen und Indikatoren: im Designer, je Unitframe ein Template.", "Look and indicators: in the designer, one template per unit frame.")
E("Die Seite „Erste Schritte“ führt durch die häufigsten Handgriffe.", "The \"First Steps\" page walks you through the most common tasks.")
E("Zu dieser Version gibt es nichts zu berichten.", "There is nothing to report for this version.")
E("Ältere Änderungen stehen im Changelog.", "Older changes are in the changelog.")
E("Neu: dieses Fenster. Nach einem Update zeigt es kurz, was sich geändert hat; abschalten lässt es sich auf der Seite „Einstellungen“.", "New: this window. After an update it briefly shows what has changed; you can turn it off on the \"Settings\" page.")
E("Behoben: nach einem Zielwechsel im Kampf zeigte das Ziel noch die Buffs und Debuffs des vorigen Ziels.", "Fixed: after switching targets in combat, the target still showed the previous target's buffs and debuffs.")
E("Neu: Bossrahmen für bis zu fünf Bosse, mit eigenem Template. Einschalten auf der Seite „Unitframes“, Lasche „Bosse“.", "New: boss frames for up to five bosses, with their own template. Turn them on on the \"Unit Frames\" page, \"Bosses\" tab.")
E("Eigene Fenster lassen sich aus einem anderen Profil holen -- etwa von einem anderen Charakter.", "Custom windows can be fetched from another profile – for example from another character.")
E("Alle Skalierungen stehen jetzt an einem Ort: Seite „Unitframes“, Lasche „Skalierung“.", "All scale sliders are now in one place: \"Unit Frames\" page, \"Scale\" tab.")
E("Schriften und Balkentexturen anderer Addons stehen zur Auswahl, wenn eines davon LibSharedMedia lädt.", "Fonts and bar textures of other addons are available if one of them loads LibSharedMedia.")
E("Gruppenfenster können ihren Titel als Reiter zeigen.", "Group windows can show their title as a tab.")
E("Jedes Gruppenfenster lässt sich für allein, 5er-Gruppe und Schlachtzug ein- und ausschalten.", "Each group window can be turned on or off for solo, party and raid.")
E("Neu: eigene Fenster -- beliebig viele, jedes mit eigenem Template, etwa ein zweites Fenster nur zum Entfluchen.", "New: custom windows – as many as you like, each with its own template, for example a second window just for decursing.")
E("Bosse", "Bosses")
E("Bossrahmen", "Boss Frames")
E("Bosse zeigen", "Show Bosses")
E("Blizzards Bossrahmen aus", "Hide Blizzard Boss Frames")
E("Bosse senkrecht anordnen", "Stack Bosses Vertically")
E("Abstand der Bosse", "Boss Spacing")
E("Zeigt Sanas Unitframes für die Bosse eines Kampfes, bis zu fünf. Sie erscheinen, sobald das Spiel einen Boss führt.", "Shows Sana's unit frames for the bosses of an encounter, up to five. They appear as soon as the game tracks a boss.")
E("Blendet die Bossrahmen des Spiels aus, damit sie nicht doppelt dastehen. Gilt nur, solange Sanas Bossrahmen gezeigt werden.", "Hides the game's boss frames so they are not shown twice. Applies only while Sana's boss frames are shown.")
E("Stapelt die Bosse untereinander. Ohne Haken stehen sie nebeneinander.", "Stacks the bosses vertically. Unchecked, they stand side by side.")
E("Der Abstand zwischen zwei Bossen.", "The gap between two bosses.")
E("|cffff4040Die Bossrahmen sind auf diesem Stand nicht zu haben.|r", "|cffff4040Boss frames are not available in this build.|r")
E("Eigene Fenster aus den anderen Profilen dieses Kontos, also von deinen anderen Charakteren. \"Fenster holen\" legt eine Kopie samt Template, Lage und Skalierung in dieses Profil; danach sind beide unabhängig.", "Custom windows from the other profiles of this account, i.e. from your other characters. \"Fetch Window\" puts a copy including template, position and scale into this profile; afterwards the two are independent.")
E("Anzeigen", "Show")
E("Alle Unitframes gemeinsam", "All Unit Frames Together")
E("Skalierung aller Unitframes", "Scale of All Unit Frames")
E("Gruppenfenster", "Group Windows")
E("Gruppe und Schlachtzug", "Group and Raid")
E("Eigenes Fenster", "Custom Window")
E("Skalierung des Fensters", "Window Scale")
E("Zur Skalierung", "Go to Scale")
E("Sichtbarkeit", "Visibility")
E("Deckkraft aller Unitframes", "Opacity of All Unit Frames")
E("Für welches eigene Fenster der Regler daneben gilt.", "Which custom window the slider next to it applies to.")
E("Die Größe nur des gewählten eigenen Fensters, malgenommen mit der Skalierung aller Unitframes.", "The size of the selected custom window only, multiplied by the scale of all unit frames.")
E("Die Größe eines Unitframes ist die gemeinsame Skalierung mal seine eigene; 1.00 heißt: wie alle anderen. Gelegte Unitframes bleiben liegen. Im Kampf wirkt eine Änderung erst danach.", "A unit frame's size is the common scale times its own; 1.00 means: like all others. Placed unit frames stay where they are. In combat a change takes effect afterwards.")
E("Welche Unitframes Sana zeigt, ob Blizzards eigene dabei verschwinden, und wie groß jedes ist.", "Which unit frames Sana shows, whether Blizzard's own disappear, and how large each one is.")
E("Sichtbarkeit und Größe", "Visibility and Size")
E("Titel als Reiter", "Title as Tab")
E("Titel der Tanks als Reiter", "Tanks Title as Tab")
E("Titel der Begleiter als Reiter", "Pets Title as Tab")
E("Blendet den Namen des Fensters als kleinen Reiter über seiner linken oberen Ecke ein -- auch außerhalb des Bearbeitungsmodus. Am Reiter lässt sich das Fenster außerhalb des Kampfes ziehen.", "Shows the window's name as a small tab above its top left corner -- outside Edit Mode as well. Outside combat the window can be dragged by its tab.")
E("Blendet \"Tanks\" als kleinen Reiter über der linken oberen Ecke des Fensters ein.", "Shows \"Tanks\" as a small tab above the window's top left corner.")
E("Blendet \"Begleiter\" als kleinen Reiter über der linken oberen Ecke des Fensters ein.", "Shows \"Pets\" as a small tab above the window's top left corner.")
E("Gruppe allein zeigen", "Show Group When Solo")
E("Gruppe in der 5er-Gruppe", "Group in 5-Player Groups")
E("Gruppe im Schlachtzug", "Group in Raids")
E("Tanks allein", "Tanks When Solo")
E("Begleiter allein", "Pets When Solo")
E("Zeigt das Gruppenfenster auch ohne Gruppe -- mit deinem eigenen Charakter.", "Shows the group window without a group as well -- with your own character.")
E("Zeigt das Gruppenfenster in der 5er-Gruppe.", "Shows the group window in 5-player groups.")
E("Zeigt das Gruppenfenster im Schlachtzug.", "Shows the group window in raids.")
E("Zeigt das Fenster auch ohne Gruppe -- mit deinem Charakter, wenn er die Rolle Tank hat.", "Shows the window without a group as well -- with your character if it has the tank role.")
E("Zeigt das Fenster auch ohne Gruppe -- mit deinem eigenen Begleiter.", "Shows the window without a group as well -- with your own pet.")
E("Zeigt das Fenster auch ohne Gruppe -- dann steht nur dein eigener Charakter darin.", "Shows the window without a group as well -- it then holds only your own character.")
E("Mitglieder senkrecht anordnen", "Arrange Members Vertically")
E("Mitglieder je Reihe", "Members per Row")
E("Abstand der Mitglieder", "Member Spacing")
E("Größe, Indikatoren und Aussehen eines Fensters stehen im Designer: dort erscheint es unter seinem Namen in der Liste \"Template\". Verschieben lässt es sich im Bearbeitungsmodus. Die Klickbelegung ist die der Gruppe. Allein zeigt ein Fenster nur dich selbst -- die Vorschau der Gruppe füllt es zum Einrichten.",
  "Size, indicators and look of a window live in the Designer: it appears there under its name in the \"Template\" list. Move it in Edit Mode. Click bindings are those of the group. Solo, a window shows only yourself -- the group preview fills it for setup.")
E("So heißt das Fenster in den Listen und an seinem Griff im Bearbeitungsmodus. Höchstens 24 Zeichen.", "The window's name in lists and on its handle in Edit Mode. 24 characters at most.")
E("Kopie der Gruppe: das Fenster sieht zunächst aus wie die Gruppe. Nur der Name: ein leeres Template, in das du im Designer legst, was du brauchst.", "Copy of the Group: the window initially looks like the group. Name Only: an empty template to which you add what you need in the Designer.")
E("Welches Fenster die Einstellungen darunter stellen.", "Which window the settings below apply to.")
E("Benennt das gewählte Fenster um. Seine Einstellungen und sein Template bleiben.", "Renames the selected window. Its settings and template are kept.")
E("Schaltet das Fenster ein oder aus, ohne es zu löschen.", "Turns the window on or off without deleting it.")
E("Alle Mitglieder oder nur eine Rolle. Heiler und Schadensklassen brauchen eine gewählte Rolle; Tanks gilt auch für Haupttanks im Schlachtzug.", "All members or a single role. Healers and damage dealers need a chosen role; Tanks also covers main tanks in a raid.")
E("Zeigt das Fenster in der 5er-Gruppe.", "Shows the window in 5-player groups.")
E("Stapelt die Mitglieder senkrecht. Ohne Haken stehen sie nebeneinander.", "Stacks the members vertically. Unchecked, they stand side by side.")
E("Nach so vielen Mitgliedern beginnt eine neue Reihe oder Spalte.", "After this many members a new row or column starts.")
E("Der Zwischenraum zwischen zwei Mitgliedern, in Bildpunkten.", "The gap between two members, in pixels.")
# ---------------------------------------------------------------- Tankfenster (0.118.0)
E("Tanks", "Tanks")
E("Alle Tanks der Gruppe noch einmal in einem eigenen Fenster.", "All tanks of the group once more in a window of their own.")
E("Tanks der Gruppe", "Tanks of the Group")
E("Tanks in eigenem Fenster zeigen", "Show Tanks in Their Own Window")
E("Tanks senkrecht anordnen", "Arrange Tanks Vertically")
E("Tanks im Schlachtzug", "Tanks in Raids")
E("Tank in der 5er-Gruppe", "Tank in 5-Player Groups")
E("Tanks je Reihe", "Tanks per Row")
E("Abstand der Tanks", "Tank Spacing")
E("Als Tank gilt, wer die Rolle Tank hat oder im Schlachtzug als Haupttank eingeteilt ist. Das Fenster lässt sich wie die Gruppe verschieben. Aussehen, Indikatoren und Klickbelegung erbt es zunächst von der Gruppe; lösen lässt sich das auf der Seite \"Vererbung\". Ein Rollenwechsel im Kampf gilt nach dem Kampf.", "A tank is anyone with the tank role or assigned as main tank in a raid. The window can be moved like the group. It initially inherits look, indicators and click bindings from the group; you can detach that on the \"Inheritance\" page. A role change during combat applies after combat.")
E("Führt alle Tanks der Gruppe zusätzlich in einem eigenen, verschiebbaren Fenster. In der Gruppe selbst bleiben sie stehen.", "Additionally lists all tanks of the group in a movable window of their own. They stay in the group itself as well.")
E("Stapelt die Tanks senkrecht. Ohne Haken stehen sie nebeneinander.", "Stacks the tanks vertically. Without the tick they stand side by side.")
E("Zeigt das Fenster im Schlachtzug.", "Shows the window in raids.")
E("Zeigt das Fenster auch in der 5er-Gruppe, in der es meist nur einen Tank gibt.", "Also shows the window in 5-player groups, where there is usually only one tank.")
E("Nach so vielen Tanks beginnt eine neue Reihe oder Spalte.", "After this many tanks a new row or column begins.")
E("Der Zwischenraum zwischen zwei Tanks, in Bildpunkten.", "The gap between two tanks, in pixels.")
# ---------------------------------------------------------------- Einstellungen (0.117.1)
E("Was dem Fenster selbst gilt: Sprache, Hilfe und Farben.", "What applies to the window itself: language, help and colors.")
E("Hilfe", "Help")
E("Info-Symbole zeigen", "Show Info Icons")
E("Farbthema", "Color Theme")
E("Immer sichtbar", "Always Visible")
E("Mouseover", "Mouseover")
E("Geändert", "Changed")
E("Dieser Wert weicht von der Vorgabe ab. Ein Klick auf den Pfeil stellt die Vorgabe wieder her.",
  "This value differs from the default. Click the arrow to restore the default.")
E("Farbenblind-Palette", "Colorblind Palette")
E("Färbt die Debuff-Arten in sechs Farben, die auch bei Farbfehlsichtigkeit auseinanderzuhalten sind. Gilt für Symbolränder, Dispelbilder und Legende, für alle Charaktere.",
  "Colors the debuff types in six colors that stay distinguishable with color vision deficiency. Applies to icon borders, dispel images and the legend, for all characters.")
E("Ein Farbthema ändert die Farben dieses Fensters, nicht die der Unitframes.", "A color theme changes the colors of this window, not those of the unit frames.")
E("Nachtblau", "Midnight Blue")
E("Wald", "Forest")
E("Glut", "Embers")
E("Violett", "Violet")
E("Graphit", "Graphite")
E("Blendet die kleinen i hinter den Beschriftungen ein oder aus. Gilt für alle Charaktere.", "Shows or hides the small i behind the labels. Applies to all characters.")
E("Die Farben dieses Fensters. Im Standard ist der Akzent die Klassenfarbe; die anderen Themen bringen ihren eigenen mit. Gilt sofort und für alle Charaktere.", "The colors of this window. In the default theme the accent is your class color; the other themes bring their own. Applies immediately and to all characters.")
# ---------------------------------------------------------------- Hilfetexte (0.117.0)
E("Welche Vorlage der Designer gerade zeigt und ändert: die eines Unitframes oder, bei der Gruppe, die eines Größenprofils.", "Which template the designer currently shows and changes: a unit frame's or, for the group, a size profile's.")
E("Vergrößert die Vorschau. Ändert nur die Ansicht, nicht das Unitframe.", "Enlarges the preview. Only changes the view, not the unit frame.")
E("Legt ein Hilfsraster über die Vorschau; die Zahl ist die Maschenweite in Bildpunkten. 0 blendet es aus.", "Puts a helper grid over the preview; the number is the grid size in pixels. 0 hides it.")
E("Beim Ziehen in der Vorschau springt die obere linke Ecke des Indikators auf den nächsten Rasterpunkt. Ohne Raster rastet nichts ein.", "While dragging in the preview, the indicator's top left corner snaps to the nearest grid point. Without a grid nothing snaps.")
E("Gilt für den Knopf „Bündig ausrichten“: Kanten von Leisten und Flächen, die höchstens so viele Bildpunkte auseinander liegen, zieht er auf eine Linie.", "Applies to the \"Align Flush\" button: edges of bars and areas that are at most this many pixels apart are pulled onto one line.")
E("Schaltet diesen Indikator ein oder aus. Ausgeschaltet bleibt er mit allen Einstellungen in der Vorlage, wird aber nicht gezeigt.", "Turns this indicator on or off. When off, it stays in the template with all its settings but is not shown.")
E("Die Bauart des Indikators: Text, Symbol, Fläche, Rahmen, eine Leiste oder Auren. Sie bestimmt, welche Einstellungen darunter erscheinen.", "The kind of indicator: text, icon, area, border, a bar or auras. It decides which settings appear below.")
E("Was der Indikator zeigt, zum Beispiel Name, Gesundheit, Bedrohung oder Buffs. Die Auswahl hängt von der Art ab.", "What the indicator shows, for example name, health, threat or buffs. The choices depend on the kind.")
E("Der feste Text, den der Indikator zeigt.", "The fixed text the indicator shows.")
E("Ob der Text links, mittig oder rechts an seinem Punkt steht.", "Whether the text is left-aligned, centered or right-aligned at its anchor point.")
E("Die Größe in Bildpunkten. Bei Schrift ist es die Schriftgröße, bei Symbolen die Kantenlänge.", "The size in pixels. For fonts it is the font size, for icons the edge length.")
E("Die Grafik der Leiste oder des Symbols: aus der Liste wählen oder einen eigenen Pfad eintragen. Bleibt die Vorschau daneben leer, stimmt der Pfad nicht.", "The graphic of the bar or icon: pick one from the list or enter your own path. If the preview next to it stays empty, the path is wrong.")
E("Die Stelle des Unitframes, an der der Indikator hängt, zum Beispiel oben links oder Mitte. Versatz waagerecht und senkrecht verschieben ihn von dort aus.", "The spot on the unit frame the indicator is attached to, for example top left or center. Horizontal and vertical offset move it from there.")
E("Was über was liegt. Ein Indikator auf einer höheren Ebene verdeckt die darunter.", "What lies on top of what. An indicator on a higher layer covers those below.")
E("Verschiebt den Indikator waagerecht, in Bildpunkten: positiv nach rechts, negativ nach links.", "Moves the indicator horizontally, in pixels: positive to the right, negative to the left.")
E("Verschiebt den Indikator senkrecht, in Bildpunkten: positiv nach oben, negativ nach unten.", "Moves the indicator vertically, in pixels: positive up, negative down.")
E("Die Breite in Bildpunkten. Bei Text begrenzt sie die Zeile; 0 heißt keine Grenze.", "The width in pixels. For text it limits the line; 0 means no limit.")
E("Die Höhe in Bildpunkten.", "The height in pixels.")
E("Mehrere Symbole stehen untereinander statt nebeneinander.", "Several icons are stacked vertically instead of side by side.")
E("Die Leiste füllt sich von unten nach oben statt von links nach rechts.", "The bar fills from bottom to top instead of from left to right.")
E("Die Farbe des Indikators. Ist Klassenfarbe oder Reaktionsfarbe angehakt, gehen die vor.", "The color of the indicator. If class color or reaction color is ticked, those take precedence.")
E("Färbt in der Klassenfarbe der Einheit statt in der eigenen Farbe.", "Uses the unit's class color instead of the custom color.")
E("Für Einheiten ohne Klasse, etwa das Ziel eines Gruppenmitglieds: grün, gelb oder rot je nach Gesinnung.", "For units without a class, such as a group member's target: green, yellow or red depending on their reaction.")
E("Ein gezeichneter Schmuckrahmen um das ganze Unitframe. „Keiner“ schaltet ihn ab.", "A drawn ornamental border around the whole unit frame. \"None\" turns it off.")
E("Die Leiste bekommt die Farbe daneben. Ohne Haken färbt der Ressourcentyp: Mana blau, Wut rot, Energie gelb.", "The bar uses the color next to this. Without the tick the resource type decides: mana blue, rage red, energy yellow.")
E("Die Farbe der Ressourcenleiste, wenn „Eigene Balkenfarbe“ angehakt ist.", "The color of the resource bar when \"Custom Bar Color\" is ticked.")
E("Zieht eine feine Linie um diese Leiste oder Fläche und hebt sie so vom Rest des Unitframes ab.", "Draws a fine line around this bar or area to set it apart from the rest of the unit frame.")
E("Statt der einfachen Linie ein fein gezeichneter Rahmen. Braucht den Haken „Akzentrand“.", "A finely drawn border instead of the plain line. Requires \"Accent Border\" to be ticked.")
E("Die Stärke der einfachen Linie in Bildpunkten. Ein Band bringt seine eigene mit.", "The thickness of the plain line in pixels. A band brings its own.")
E("Die Farbe der einfachen Linie. Ein Band bringt seine eigene mit.", "The color of the plain line. A band brings its own.")
E("Schneidet zu langen Text am Rand des Unitframes ab und setzt drei Punkte. Eine eingetragene Breite geht vor.", "Cuts off text that is too long at the edge of the unit frame and adds three dots. An entered width takes precedence.")
E("Wie sich der Indikator bewegt (Bedrohung, Gesundheitswarnung): blinken, pulsieren oder als Lauflicht. „Aus“ lässt ihn stillstehen.", "How the indicator moves (threat, low health warning): blink, pulse or running light. \"Off\" keeps it still.")
E("Der Indikator erscheint, solange die Gesundheit unter diesem Anteil liegt. Tote und Abwesende warnen nicht.", "The indicator appears while health is below this percentage. Dead and offline players do not warn.")
E("Die Geschwindigkeit der Animation. 100 ist das normale Tempo.", "The speed of the animation. 100 is normal speed.")
E("Alle Unitframes bewegen sich gemeinsam, das wirkt ruhiger. Ohne Haken beginnt jedes in dem Moment, in dem es Bedrohung bekommt.", "All unit frames move in step, which looks calmer. Without the tick each one starts at the moment it gains threat.")
E("Ab welcher Bedrohung der Indikator erscheint: 1 hohe Bedrohung, 2 tankend, 3 sicher tankend.", "The threat level from which the indicator appears: 1 high threat, 2 tanking, 3 securely tanking.")
E("Färbt nach Bedrohungsstufe gelb, orange oder rot statt in der eigenen Farbe.", "Colors by threat level in yellow, orange or red instead of the custom color.")
E("Das Erholt-Symbol bewegt sich. Ohne Haken steht es still.", "The resting icon is animated. Without the tick it stays still.")
E("Der Umriss des Portraits: eckig, abgerundet oder rund.", "The outline of the portrait: square, rounded or round.")
E("Der Eckradius bei der Form „Abgerundet“.", "The corner radius for the \"Rounded\" shape.")
E("Schneidet das Bild rundum an und holt es so näher heran, in Prozent je Seite. Gilt für das Bild der Einheit, nicht für das Klassensymbol.", "Crops the image all around and so brings it closer, in percent per side. Applies to the unit's picture, not to the class icon.")
E("Das Portrait verliert seine Farbe, solange die Einheit tot ist.", "The portrait loses its color while the unit is dead.")
E("Das Portrait verliert seine Farbe, solange der Spieler nicht verbunden ist.", "The portrait loses its color while the player is disconnected.")
E("Wie stark die Ecken der Fläche abgerundet sind. 0 ergibt scharfe Ecken.", "How strongly the corners of the area are rounded. 0 gives sharp corners.")
E("Zieht eine Linie um die Fläche. Dicke und Farbe stehen darunter.", "Draws a line around the area. Thickness and color are set below.")
E("Die Stärke des Randes in Bildpunkten.", "The thickness of the border in pixels.")
E("Die Farbe der Linie um die Fläche.", "The color of the line around the area.")
E("Legt einen weichen Schatten hinter die Fläche.", "Puts a soft shadow behind the area.")
E("Wie dunkel der Schatten ist.", "How dark the shadow is.")
E("Die Farbe der Gesundheitsleiste, wenn weder Klassenfarbe noch Reaktionsfarbe noch Farbverlauf gilt.", "The color of the health bar when neither class color, reaction color nor gradient applies.")
E("Die Farbe des fehlenden Teils der Gesundheit.", "The color of the missing part of the health.")
E("Die Leiste wechselt mit sinkender Gesundheit von Grün über Gelb nach Rot.", "The bar shifts from green through yellow to red as health drops.")
E("Eine technische Einstellung für den Farbverlauf. Bleibt die Leiste trotz Verlauf immer grün, hier auf 0 bis 100 stellen. /sana leben misst, was der Client liefert.", "A technical setting for the gradient. If the bar always stays green despite the gradient, set this to 0 to 100. /sana health measures what the client delivers.")
E("Eine helle Kante am Ende der Füllung; sie macht kleine Änderungen der Gesundheit besser sichtbar.", "A bright edge at the end of the fill; it makes small health changes easier to see.")
E("Wie hell die Glanzkante leuchtet.", "How bright the gloss edge is.")
E("Der Zwischenraum zwischen zwei Punkten, in Bildpunkten.", "The gap between two points, in pixels.")
E("Zeigt Kreise statt Rechtecke. Der Durchmesser ist die kleinere der beiden Kanten.", "Shows circles instead of rectangles. The diameter is the smaller of the two edges.")
E("Die Punkte bekommen die Farbe daneben. Ohne Haken färbt der Ressourcentyp.", "The points use the color next to this. Without the tick the resource type decides.")
E("Die Farbe der Punkte, wenn „Eigene Punktfarbe“ angehakt ist.", "The color of the points when \"Custom Point Color\" is ticked.")
E("Die feste Breite eines Punktes. Bei 0 teilen sich die Punkte die Breite des Indikators.", "The fixed width of one point. At 0 the points share the indicator's width.")
E("Die feste Höhe eines Punktes. Bei 0 nehmen die Punkte die Höhe des Indikators.", "The fixed height of one point. At 0 the points take the indicator's height.")
E("An welcher Gesundheitsleiste die Vorschau hängt; Lage und Größe folgen ihr. Leer heißt: die erste, die es gibt.", "Which health bar the preview is attached to; position and size follow it. Empty means the first one there is.")
E("Die Farbe für Heilung, die du selbst gerade wirkst.", "The color for healing you are casting yourself.")
E("Die Farbe für Heilung, die andere gerade wirken.", "The color for healing others are casting.")
E("Die Farbe für Schilde, die Schaden abfangen.", "The color for shields that absorb damage.")
E("Die Farbe für Effekte, die eintreffende Heilung schlucken.", "The color for effects that absorb incoming healing.")
E("Zeigt deine Heilung und die der anderen in zwei Farben. Ohne Haken haben beide die Farbe „Eigene Heilung“.", "Shows your healing and that of others in two colors. Without the tick both use the \"Own Heals\" color.")
E("Zeigt Schilde als eigenes Stück hinter der Gesundheit.", "Shows shields as a separate segment behind the health.")
E("Zeigt, wie viel der nächsten Heilung geschluckt wird.", "Shows how much of the next healing will be absorbed.")
E("Färbt die eintreffende Heilung in der Klassenfarbe der Einheit. Schild und Heilabsorption behalten ihre Farben.", "Colors incoming healing in the unit's class color. Shield and heal absorption keep their colors.")
E("Wie deckend Heilung, Schild und Heilabsorption gezeichnet werden.", "How opaque healing, shield and heal absorption are drawn.")
E("Die Farbe der Leiste bei einem gewöhnlichen Zauber.", "The color of the bar for an ordinary cast.")
E("Die Farbe der Leiste bei einem kanalisierten Zauber.", "The color of the bar for a channeled spell.")
E("Die Farbe der Leiste, wenn der Zauber nicht unterbrochen werden kann.", "The color of the bar when the spell cannot be interrupted.")
E("Die Farbe von Zaubername und Zeit auf der Leiste.", "The color of the spell name and time on the bar.")
E("Zeigt die verbleibende Wirkzeit als Zahl.", "Shows the remaining cast time as a number.")
E("Wechselt auf die Farbe „Nicht unterbrechbar“, wenn der Zauber nicht unterbrochen werden kann.", "Switches to the \"Not Interruptible\" color when the spell cannot be interrupted.")
E("Die Kantenlänge eines Aurensymbols in Bildpunkten.", "The edge length of one aura icon in pixels.")
E("Der Zwischenraum zwischen zwei Symbolen, in Bildpunkten.", "The gap between two icons, in pixels.")
E("Buffs ohne eigenen Eintrag erscheinen hinter den eigenen Zaubern. Ohne Haken zeigt der Indikator nur die eigenen Zauber.", "Buffs without a custom entry appear behind the custom spells. Without the tick the indicator shows only the custom spells.")
E("Kürzt die Buff-Listen auf Namen, die dieses Wort enthalten. Mit Enter bestätigen; leeren zeigt wieder alle.", "Shortens the buff lists to names containing this word. Confirm with Enter; clearing it shows all again.")
E("Die Buff-Listen zeigen nur Buffs, deren Name im Zauberbuch dieses Charakters steht. Für einen fremden Buff den Haken kurz lösen.", "The buff lists show only buffs whose name is in this character's spellbook. Untick briefly to pick another class's buff.")
E("Zeigt nur Buffs, die du selbst gewirkt hast.", "Shows only buffs you cast yourself.")
E("Wie viele Symbole der Indikator höchstens zeigt. 0 setzt keine Grenze.", "The most icons the indicator will show. 0 sets no limit.")
E("Zeigt nur lang laufende Buffs wie Mal der Wildnis oder Seelenstärke. Sana lernt sie außerhalb des Kampfes von selbst.", "Shows only long-running buffs such as Mark of the Wild or Fortitude. Sana learns them by itself outside of combat.")
E("Zauberkennungen, durch Komma getrennt. Ist das Feld gefüllt, zeigt der Indikator nur diese Zauber.", "Spell IDs, separated by commas. If the field is filled, the indicator shows only these spells.")
E("Dieser Buff erscheint in diesem Indikator nicht mehr. Die Liste zeigt Buffs, die Sana schon gesehen hat.", "This buff no longer appears in this indicator. The list shows buffs Sana has already seen.")
E("Nimmt einen Buff aus der Ausblendliste heraus.", "Takes a buff off the hide list.")
E("Die Erweiterung von „Nur eigene“: zeigt Buffs, die dein Charakter selbst wirken kann, auch wenn sie nicht von ihm stammen -- etwa von einem Klassenkollegen. Wirkt nur bei Charakteren, die den Buff im Zauberbuch haben; sonst ruht der Eintrag.", "The extension of \"Own Only\": shows buffs your character can cast itself even when they do not come from it -- for example the same buff from another player of your class. The entry only takes effect on characters who have the buff in their spellbook; on all others it is dormant.")
E("Hebt die Ausnahme auf; der Buff erscheint wieder nur, wenn du ihn gewirkt hast.", "Removes the exception; the buff appears again only when you cast it.")
E("Zauberkennungen, durch Komma getrennt, die dieser Indikator nie zeigt.", "Spell IDs, separated by commas, that this indicator never shows.")
E("Zeigt entfernbare Magie-Effekte.", "Shows removable magic effects.")
E("Zeigt entfernbare Flüche.", "Shows removable curses.")
E("Zeigt entfernbare Krankheiten.", "Shows removable diseases.")
E("Zeigt entfernbare Gifte.", "Shows removable poisons.")
E("Zeigt Blutungen.", "Shows bleeds.")
E("Zeigt Raserei-Effekte.", "Shows enrage effects.")
E("Färbt das ganze Unitframe in der Farbe der Art, solange ein entfernbarer Debuff anliegt.", "Tints the whole unit frame in the type's color while a removable debuff is present.")
E("Wie deckend die Einfärbung ist.", "How opaque the tint is.")
E("Ob die Farbe als gleichmäßige Fläche oder als auslaufender Verlauf über dem Unitframe liegt.", "Whether the color lies on the unit frame as an even area or as a fading gradient.")
E("Wie weit der Verlauf von unten nach oben reicht. Gilt nur bei der Einfärbung „Verlauf“.", "How far the gradient reaches from the bottom upward. Only applies to the \"Gradient\" tint.")
E("Zeigt die verbleibende Zeit als Zahl auf dem Symbol.", "Shows the remaining time as a number on the icon.")
E("Zeigt die Zahl der Stapel auf dem Symbol.", "Shows the number of stacks on the icon.")
E("Ein dunkler Zeiger, der im Uhrzeigersinn über das Symbol läuft und die verbleibende Zeit zeigt.", "A dark sweep that runs clockwise over the icon and shows the remaining time.")
E("Ein schmaler Balken am unteren Rand des Buffs, der mit der Restzeit schrumpft. Er trägt die Farbe der Darstellung.", "A narrow bar at the bottom edge of the buff that shrinks with the remaining time. It uses the display color.")
E("Nur Zauber meiner Klasse", "Only My Class's Spells")
E("Rechtsklick: andocken", "Right-click: dock")
E("Ein Profil trägt das Aussehen der Unitframes (Maße, Indikatoren) und ihr Raster (je Block, Richtung, Abstände). Es beginnt als Kopie dessen, was für diese Größe bisher galt. Zum Bearbeiten im Designer in der Liste \"Template\" den Eintrag \"Gruppe (bis 25)\" wählen; die Lasche Gruppe stellt dann das Raster dieses Profils. Ohne eigenes Profil gilt das der nächstkleineren Größe. Ein abgewählter Haken schaltet das Profil ab, löscht es aber nicht. Gewechselt wird nur außerhalb des Kampfes.", "A profile holds the look of the unit frames (size, indicators) and their grid (per block, direction, spacing). It starts as a copy of what applied to that size before. To edit it, pick the entry \"Group (up to 25)\" in the designer's \"Template\" list; the Group tab then sets the grid of that profile. Without its own profile, a size uses that of the next smaller one. Unticking a box switches the profile off but does not delete it. Switching only happens out of combat.")
E("Mitglieder", "members")
E("bis", "up to")
E("Unitframe-Profil:", "Unit frame profile:")
E("Eigenes Profil bis 40", "Own Profile (Max 40)")
E("Eigenes Profil bis 25", "Own Profile (Max 25)")
E("Eigenes Profil bis 10", "Own Profile (Max 10)")
E("Eigene Unitframes je Gruppengröße", "Unit Frames per Group Size")
E("Titelleisten \"Gruppe 1\", \"Gruppe 2\" ... zeigen", "Show Title Bars \"Group 1\", \"Group 2\" ...")
E("Mit Titelleisten stehen die Mitglieder nach ihrer Schlachtzugsgruppe: jede Gruppe ist ein Block mit ihrem Titel darüber, leere Gruppen fallen weg. \"Unitframes je Block\" gilt dann nicht. \"Senkrecht anordnen\" auf der Lasche Gruppe stellt die Gruppen als Spalten nebeneinander, sonst als Zeilen untereinander. Umgeordnet wird nur außerhalb des Kampfes. Die Gruppenvorschau zeigt die Titel ab sechs Plätzen.", "With title bars, members are arranged by raid group: each group is a block with its title above it, and empty groups are skipped. \"Unit Frames per Block\" does not apply then. \"Arrange Vertically\" on the Group tab places the groups as columns side by side, otherwise as rows. Reordering only happens out of combat. The group preview shows the titles from six slots up.")
E("Titelleisten der Schlachtzugsgruppen und eigene Unitframes je Gruppengröße.", "Title bars for raid groups and separate unit frames per group size.")
E("Gruppen des Schlachtzugs", "Raid Groups")
E("Die Begleiter der Gruppenmitglieder in einem eigenen Fenster.", "The pets of your group members in a window of their own.")
E("Gruppenbegleiter", "Group Pets")
E("Begleiter der Gruppe", "Group Pets")
E("Begleiter in eigenem Fenster zeigen", "Show Pets in Their Own Window")
E("Begleiter senkrecht anordnen", "Arrange Pets Vertically")
E("Begleiter in der 5er-Gruppe", "Pets in 5-Player Groups")
E("Begleiter im Schlachtzug", "Pets in Raids")
E("Begleiter je Reihe", "Pets per Row")
E("Abstand der Begleiter", "Pet Spacing")
E("Akzentrand", "Accent Border")
E("Art des Akzentrands", "Accent Border Style")
E("Art des Randes", "Border Style")
E("Eigene Skalierung", "Own Scale")
E("Dorthin", "Go There")
E("Die Größe von Gruppe und Schlachtzug zusammen. Sie wird mit der Skalierung aller Unitframes malgenommen; 1.00 heißt: wie alle anderen.", "The size of group and raid together. It is multiplied by the scale of all unit frames; 1.00 means: like all the others.")
E("Die Größe nur dieses Unitframes. Sie wird mit der Skalierung aller Unitframes malgenommen; 1.00 heißt: wie alle anderen. Das Unitframe bleibt dabei liegen, wo es ist.", "The size of this unit frame only. It is multiplied by the scale of all unit frames; 1.00 means: like all the others. The unit frame stays where it is.")
E("Wie der Rand der Fläche aussieht: eine einfache Linie in eigener Dicke und Farbe oder ein fein gezeichnetes Band. Braucht den Haken „Rand“.", "How the border of the surface looks: a plain line with its own thickness and color, or a finely drawn band. Needs the \"Border\" checkbox.")
E("Linie", "Line")
E("Dicke des Akzentrands", "Accent Border Thickness")
E("Farbe des Akzentrands", "Accent Border Color")
E("Zierrahmen", "Ornamental Frame")
E("Keiner", "None")
E("Gold", "Gold")
E("Bronze", "Bronze")
E("Eisen", "Iron")
E("Silber", "Silver")
E("Stein", "Stone")
E("Goldkette", "Gold Chain")
E("Blattkette", "Leaf Chain")
E("Holzleisten", "Wooden Bars")
E("Messingprofil", "Brass Profile")
E("Bronzefries", "Bronze Frieze")
E("Rohr", "Tube")
E("Rillen", "Grooves")
E("Segmente", "Segments")
E("Schuppen", "Scales")
E("Diamant", "Diamond")
E("Sand", "Sand")
E("Holz", "Wood")
E("Korn", "Grain")

# Schriftwahl
E("Schrift wählen", "Choose Font")
E("Zurück", "Back")
E("Weiter", "Next")
E("Eigene Datei", "Custom File")
E("Nehmen", "Use")
E("Jetzt eingestellt", "Current")
E("(nicht zu setzen)", "(cannot be set)")
E("|cffff4040keine Schriften gefunden|r", "|cffff4040no fonts found|r")
E("Hell, klein", "Light, Small")
E("Hell", "Light")
E("Hell, groß", "Light, Large")
E("Normal, klein", "Normal, Small")
E("Normal", "Normal")
E("Normal, groß", "Normal, Large")
E("Normal, sehr groß", "Normal, Very Large")
E("Grau, klein", "Gray, Small")
E("Grau", "Gray")
E("Grün", "Green")
E("Zahlen, klein", "Numbers, Small")
E("Zahlen", "Numbers")
E("Zahlen, groß", "Numbers, Large")
E("Zahlen, sehr groß", "Numbers, Very Large")
E("Zahlen, gelb", "Numbers, Yellow")
E("System, klein", "System, Small")
E("System mit Schatten", "System with Shadow")
E("System mit Umriss", "System with Outline")
E("Quest (verziert)", "Quest (Ornate)")
E("Questtitel (verziert)", "Quest Title (Ornate)")
E("Gebietsname (groß)", "Zone Name (Large)")
E("Untergebiet", "Subzone")
E("Friz Quadrata (Standard)", "Friz Quadrata (Default)")
E("Arial Narrow (schmal)", "Arial Narrow (Narrow)")
E("Morpheus (verziert)", "Morpheus (Ornate)")

# Blizzards Einstellungsliste
E("Öffnen", "Open")
E("Fenster öffnen", "Open Window")

# ---------------------------------------------------------------- Zustandswoerter auf den Unitframes
E("Offline", "Offline")
E("Geist", "Ghost")
E("Belebung", "Resurrecting")
E("Beschwörung", "Summon")
E("Angenommen", "Accepted")
E("Abgelehnt", "Declined")
E("Andere Gruppe", "Other Group")
E("Trinkt", "Drinking")
E("Kampf", "Combat")
E("Anfuehrer", "Leader")
E("Marker", "Marker")
E("Erholt", "Resting")
E("bereit", "ready")
E("Elite", "Elite")
E("Selten", "Rare")
E("Schwach", "Weak")
E("80 Elite", "80 Elite")

if fehler:
    for a, n in fehler:
        print("ANFANG nicht eindeutig (%d):" % n, a)
    sys.exit(1)

def q(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n') + '"'

out = []
out.append('''--[[
Englisch: die Uebersetzung der Oberflaeche.

ERZEUGT -- die Quelle ist Werkzeug-sprache.py. Jeder Schluessel ist der
deutsche Text, WIE ER IM CODE STEHT (Kern/Sprache.lua erklaert, warum).
Aendert sich dort ein Wort, trifft der Schluessel nicht mehr, und der
Text erscheint deutsch -- Pruefung/sprache_dry.lua meldet es.

MUSTER (unten) sind fuer Texte, die der Code zusammensetzt: eine Zahl,
ein Name, eine Farbe um einen Satz. Sie werden nur gefragt, wenn der
ganze Text in der Tabelle fehlt.
]]
local _, S = ...
local L = S.kern.sprache

L.Lade("en", {
''')
for de in sorted(T):
    out.append('    [%s] = %s,\n' % (q(de), q(T[de])))
out.append('})\n')
out.append(r"""
-------------------------------------------------
-- MUSTER: zusammengesetzte Texte. {Lua-Muster, Ersatz}; der Ersatz ist
-- eine gsub-Zeichenkette (%1 ...) oder eine Funktion der Fundstuecke.
-- Die Reihenfolge zaehlt: das erste, das trifft, gilt.
-------------------------------------------------
local T = L.T
L.Muster("en", {
    {"^   |cffffd100%(geerbt von (.-)%)|r$", function(a)
        return "   |cffffd100(inherited from " .. T(a) .. ")|r" end},
    {"^(.-) |cff808080%(Vorgabe%)|r$", function(a)
        return T(a) .. " |cff808080(default)|r" end},
    {"^(.-)  (%d+ x %d+)$", function(a, b) return T(a) .. "  " .. b end},
    {"^(%d+) Mitglieder$", "%1 members"},
    {"^Version ([%d%.]+) ist verfügbar %(installiert: ([%d%.]+)%) %-%- zu holen auf CurseForge%.$",
        "Version %1 is available (installed: %2) -- get it on CurseForge."},
    {"^|cffffd100Version ([%d%.]+) ist verfügbar %(installiert: ([%d%.]+)%)%.|r$",
        "|cffffd100Version %1 is available (installed: %2).|r"},
    {"^Installiert: ([%d%.]+)%. Von einer neueren Version ist bisher nichts bekannt%.$",
        "Installed: %1. No newer version is known so far."},
    {"^Empfohlen: (.+)$", "Recommended: %1"},
    -- Designer, "Aussehen je Zauber" (0.167.0). Der Zaubername kommt
    -- vom Client und bleibt; nur "Übrige Buffs" ist ein Text von Sana.
    {"^2  Aussehen für: (.+)$", function(a)
        return "2  Appearance For: " .. (a == "Übrige Buffs" and T(a) or a) end},
    {"^Eingerichtet:  (.+)$", "Configured:  %1"},
    -- Ein Farbfeld vor einem Namen vom Client (Designer, Schriftfarbe
    -- je Klasse): nichts zu übersetzen.
    {"^(|T[^|]+|t .+)$", "%1"},
    {"^Belegung %-%- (%d+) Zeilen(.*)$", "Bindings -- %1 rows%2"},
    {"^Was (.-) übernimmt$", function(a) return "What " .. T(a) .. " inherits" end},
    {"^Zeigt: (.*)$", "Shows: %1"},
    {"^Gemessen wird mit %((.-)%)$", "Measured with (%1)"},
    {"^Preset geladen als Profil \"(.-)\"%. Das bisherige Profil bleibt erhalten%.$",
        "Preset loaded as profile \"%1\". Your previous profile is kept."},
    {"^Preset angelegt als \"(.-)\", aber nicht gewählt: (.*)$", function(a, b)
        return "Preset created as \"" .. a .. "\", but not selected: " .. T(b) end},
    {"^Kein Preset: (.*)$", function(a) return "No preset: " .. T(a) end},
    {"^Geht nicht: (.*)$", function(a) return "Not possible: " .. T(a) end},
    {"^Angelegt: (.-) %(Auswählen und Menü wie beim Standard%)$",
        "Created: %1 (select and menu as in Standard)"},
    {"^Angelegt: (.*)$", "Created: %1"},
    {"^Kopiert nach: (.*)$", "Copied to: %1"},
    {"^Gelöscht: (.*)$", "Deleted: %1"},
    {"^Du bist hier: (.-)%. Beim Verlassen zurück auf: (.-)%.$",
        "You are here: %1. On leaving, back to: %2."},
    {"^Du bist hier: (.-)%.$", "You are here: %1."},
    {"^|cffff8040Nicht zu verstecken: (.*)|r$", "|cffff8040Cannot be hidden: %1|r"},
    {"^Kein Export: (.*)$", function(a) return "No export: " .. T(a) end},
    {"^Kein Import: (.*)$", function(a) return "No import: " .. T(a) end},
    {"^Eingefügt als Profil \"(.-)\" %-%- oben wählen%.$",
        "Imported as profile \"%1\" -- choose it above."},
    {"^Profil \"(.-)\": (.*)$", function(a, b)
        return "Profile \"" .. a .. "\": " .. T(b) end},
    {"^Klickprofil \"(.-)\": (.*)$", function(a, b)
        return "Click profile \"" .. a .. "\": " .. T(b) end},
    {"^länger als (%d+) Zeichen$", "longer than %1 characters"},
    {"^Das eigene Preset %(Stand (.-)%)%. Wird als neues Profil angelegt%.$",
        "Your own preset (as of %1). It is created as a new profile."},
    {"^Das eigene Preset%. Wird als neues Profil angelegt%.$",
        "Your own preset. It is created as a new profile."},
    {"^Das mitgelieferte Anfangsprofil %(Stand (.-)%)%. Wird als neues Profil angelegt%.$",
        "The shipped starter profile (as of %1). It is created as a new profile."},
    {"^Das mitgelieferte Anfangsprofil%. Wird als neues Profil angelegt%.$",
        "The shipped starter profile. It is created as a new profile."},
    {"^Bis zu fünf Bosse, jeder an seinem festen Platz%. Aussehen, Maße, Indikatoren und Klickbelegung stehen unter dem Unitframe \"(.-)\"; anfangs erbt es alles vom Ziel%. Die Vorschau zeigt alle fünf Plätze mit dem Reiter \"Bosse\" zum Einrichten und Verschieben; mit Kampfbeginn endet sie%.$",
        function(a)
            return "Up to five bosses, each in its fixed slot. Appearance, size, indicators and click bindings are under the unit frame \""
                .. T(a) .. "\"; initially it inherits everything from the target. The preview shows all five slots with the \"Bosses\" tab for setup and moving; it ends when combat starts." end},
    {"^Aussehen, Maße, Indikatoren und Klickbelegung stehen unter dem Unitframe \"(.-)\"%. Ohne Ziel kein Unitframe; im Kampf entsteht keines%.$",
        function(a)
            return "Appearance, size, indicators and click bindings are under the unit frame \""
                .. T(a) .. "\". No target, no unit frame; none is created in combat." end},
    {"^Das Fenster lässt sich wie die Gruppe verschieben%. Aussehen, Maße, Indikatoren und Klickbelegung stehen unter dem Unitframe \"(.-)\"; die Klickbelegung erbt zunächst von der Gruppe%. Wer im Kampf einen Begleiter ruft, rückt danach auf%.$",
        function(a)
            return "The window can be moved like the group. Appearance, size, indicators and click bindings are under the unit frame \""
                .. T(a) .. "\"; click bindings initially inherit from the group. A pet summoned in combat moves up afterwards." end},
    {"^Außerhalb steht ein Unitframe auf ([%d%.,]+) statt 1,00%.$",
        "Out of range a unit frame is at %1 instead of 1.00."},
    {"^|cffff4040Im Kampf%.|r Geschützte Unitframes lassen sich jetzt nicht verschieben %-%- was hier angestossen wird, holt (.-) nach dem Kampf nach%.$",
        "|cffff4040In combat.|r Protected unit frames cannot be moved now -- whatever is started here, %1 catches up after combat."},
    {"^|cffffd100%.%.%. (%d+) weitere Zeilen %-%- ganz in |r|cff66ccff(.-)|r$",
        "|cffffd100... %1 more lines -- all of them in |r|cff66ccff%2|r"},
    -- ZULETZT, weil es am meisten trifft: eine Farbe um einen Text.
    {"^(|c%x%x%x%x%x%x%x%x)([^|]+)(|r)$", function(a, b, c)
        return a .. T(b) .. c end},
})
""")
open('Sprache/Englisch.lua', 'w', encoding='utf8', newline='\n').write(''.join(out))
print("Eintraege:", len(T))

# ---------------------------------------------------------------------
# Die weiteren Sprachen
# ---------------------------------------------------------------------
import json, os
unvollstaendig = False
for kurz, datei, name in WEITERE:
    quelle = 'Werkzeug-sprache-%s.json' % kurz
    U = {}
    if os.path.exists(quelle):
        U = json.load(open(quelle, encoding='utf8'))
    U.update(MEHR[kurz])
    fehlt = [de for de in T if de not in U or not isinstance(U[de], str)]
    zuviel = [de for de in U if de not in T]
    for de in fehlt[:40]:
        print("FEHLT (%s): %s" % (kurz, de[:150].replace('\n', '\\n')))
    if fehlt:
        print("%s: %d Texte ohne Uebersetzung" % (name, len(fehlt)))
        unvollstaendig = True
    musterdatei = 'Werkzeug-sprache-%s.muster' % kurz
    muster = open(musterdatei, encoding='utf8').read() if os.path.exists(musterdatei) else ''
    o = []
    o.append("""--[[
%s: die Uebersetzung der Oberflaeche.

ERZEUGT -- die Quelle ist Werkzeug-sprache.py mit
Werkzeug-sprache-%s.json und Werkzeug-sprache-%s.muster. Jeder
Schluessel ist der deutsche Text, WIE ER IM CODE STEHT
(Kern/Sprache.lua erklaert, warum). Was hier fehlt, erscheint englisch.
]]
local _, S = ...
local L = S.kern.sprache

L.Lade("%s", {
""" % (name, kurz, kurz, kurz))
    for de in sorted(T):
        if de in U and isinstance(U[de], str):
            o.append('    [%s] = %s,\n' % (q(de), q(U[de])))
    o.append('})\n\nlocal T = L.T\nL.Muster("%s", {\n' % kurz)
    o.append(muster)
    if muster and not muster.endswith('\n'):
        o.append('\n')
    o.append('})\n')
    open('Sprache/%s.lua' % datei, 'w', encoding='utf8', newline='\n').write(''.join(o))
    print("%s: %d Eintraege, %d ueberzaehlig in der Quelle" % (name, len(T) - len(fehlt), len(zuviel)))
if unvollstaendig:
    sys.exit(1)
