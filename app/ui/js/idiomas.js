// Pantalla Idiomas (main/APP.md §14): la academia de idiomas del Panel Oposición (main/IDIOMAS.md) en la app. Lee el paquete de
// contenido (TCEE/idiomas) y los datos del perfil (TCEE/idiomas-<nombre>/) con la misma lógica que el panel, cargada tal cual
// (main/extension/idiomas.js, idiomasTextos.js y la tabla de textos media/i18n-idiomas.js): la interfaz sale en la lengua estudiada
// o en castellano, como diga el perfil («Idioma del panel»).
// v0.1: Inicio (sesiones, cuaderno de errores, últimas sesiones, fichas por bloque y nivel con sus roscos), Ficha, Práctica con la
// corrección del panel, Clases (lista y cada clase con su audio y su transcripción) y la biblioteca de textos con Comprensión lectora
// y auditiva (voz del sistema). v0.2: subrayados y notas en las fichas, Mi diccionario y el diccionario bilingüe, Libreta, Ajustes
// (idiomasPersonal.js), Practica los verbos (idiomasVerbos.js), Expresión escrita, oral y Examen sin grabar (idiomasExpresion.js).
// Lo que se hace aquí es DE PRUEBA: vive en la memoria de la página y no se guarda (aviso con «Deshacer»).
// Direcciones: #idiomas · #idiomas?ficha=fr.g.adjetivos · #idiomas?vista=clases · #idiomas?clase=<id> · #idiomas?vista=biblioteca
//   · #idiomas?vista=diccionario|libreta|ajustes|verbos|escritura|oral|examen
'use strict';
window.PantallaIdiomas = (() => {
  const { esc } = window.LatexHTML;
  const guardado = () => (window.App && window.App.guardado) || { leer: (k, d) => d, poner() {} };
  const NIVELES = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];
  const DESC_NIVEL = {
    A1: 'Frases muy básicas: presentarte, pedir algo sencillo.', A2: 'Situaciones cotidianas: compras, viajes, trabajo sencillo.',
    B1: 'Te desenvuelves: cuentas experiencias y das opiniones sencillas.', B2: 'Sigues debates y artículos; argumentas con cierta soltura.',
    C1: 'Textos largos y complejos; te expresas con fluidez y precisión.', C2: 'Lo entiendes prácticamente todo; matizas como un nativo.',
  };
  const BLOQUES = ['gramatica', 'lexico', 'fonetica', 'destrezas'];
  // rótulos de las tarjetas en cada lengua (los mismos que el panel, media/idiomas.js)
  const T = {
    es: { gramatica: 'Gramática', lexico: 'Léxico', fonetica: 'Fonética', destrezas: 'Destrezas', todas: 'Todas',
      nueva: 'Nueva', aprendiendo: 'Aprendiendo', dominada: 'Dominada', repasar: 'Para repasar', prep: 'Ficha en preparación',
      ejercicios: 'ejercicios', sesiones: (n) => `${n} ${n === 1 ? 'sesión' : 'sesiones'}`, repaso: 'Repaso',
      fichas: (n) => `${n} ${n === 1 ? 'ficha' : 'fichas'}`, dominadas: (n) => `${n} dominada${n === 1 ? '' : 's'}`, conNota: 'Con anotaciones',
      avance: 'Avance', dominio: 'Dominio', hechos: (a, b) => `${a} de ${b} ejercicios hechos`,
      vacio: 'No hay materias de este bloque en este nivel.', oficial: 'Rótulo oficial', sinEmpezar: 'Sin empezar', loc: 'es-ES' },
    fr: { gramatica: 'Grammaire', lexico: 'Lexique', fonetica: 'Phonétique', destrezas: 'Compétences', todas: 'Toutes',
      nueva: 'Nouvelle', aprendiendo: 'En cours', dominada: 'Maîtrisée', repasar: 'À réviser', prep: 'Fiche en préparation',
      ejercicios: 'exercices', sesiones: (n) => `${n} séance${n === 1 ? '' : 's'}`, repaso: 'Révision',
      fichas: (n) => `${n} fiche${n === 1 ? '' : 's'}`, dominadas: (n) => `${n} maîtrisée${n === 1 ? '' : 's'}`, conNota: 'Avec des notes',
      avance: 'Avancée', dominio: 'Maîtrise', hechos: (a, b) => `${a} exercices faits sur ${b}`,
      vacio: 'Aucune matière de ce bloc à ce niveau.', oficial: 'Intitulé officiel', sinEmpezar: 'Pas encore commencée', loc: 'fr-FR' },
    en: { gramatica: 'Grammar', lexico: 'Vocabulary', fonetica: 'Pronunciation', destrezas: 'Skills', todas: 'All',
      nueva: 'New', aprendiendo: 'Learning', dominada: 'Mastered', repasar: 'Due for review', prep: 'Coming soon',
      ejercicios: 'exercises', sesiones: (n) => `${n} session${n === 1 ? '' : 's'}`, repaso: 'Review',
      fichas: (n) => `${n} card${n === 1 ? '' : 's'}`, dominadas: (n) => `${n} mastered`, conNota: 'With notes',
      avance: 'Progress', dominio: 'Mastery', hechos: (a, b) => `${a} of ${b} exercises done`,
      vacio: 'No topics in this block at this level.', oficial: 'Official label', sinEmpezar: 'Not started', loc: 'en-GB' },
  };
  // seis destrezas y competencias y las sesiones especiales (vs: aún solo en VS Code; desde la v0.2, ninguna)
  const DESTREZAS = [
    ['gramatica', '🧩', 'Gramática', 'Competencia gramatical'],
    ['lexico', '🔤', 'Léxico', 'Vocabulario y expresiones'],
    ['lectura', '📖', 'Comprensión lectora', 'Leer un texto y resumirlo'],
    ['escucha', '🎧', 'Comprensión auditiva', 'Escuchar un texto y resumirlo'],
    ['escrito', '✍️', 'Expresión escrita', 'Tareas con rúbrica y corrección'],
    ['oral', '🗣️', 'Expresión oral', 'Exposición, lectura y tribunal'],
  ];
  const ESPECIALES = [
    ['repaso', '⟳', 'Repaso', 'Fichas con el repaso vencido'],
    ['azar', '🎲', 'Al azar', 'Según tus puntos débiles'],
    ['examen', '🎓', 'Examen', 'Escrito y oral, como el BOE'],
  ];
  // sesiones que abren una vista de las partes de idiomasExpresion.js
  const VISTA_SESION = { escrito: 'escritura', oral: 'oral', examen: 'examen' };
  const NOMBRE_SESION = { gramatica: 'Gramática', lexico: 'Léxico', repaso: 'Repaso', azar: 'Al azar', ficha: 'Ficha', errores: 'Errores', examen: 'Examen',
    lectura: 'Comprensión lectora', escucha: 'Comprensión auditiva', escrito: 'Escritura', oral: 'Oral', verbos: 'Verbos' };
  const TIPO_EJ = { hueco: 'Completa', eleccion: 'Elige', transformar: 'Transforma', corregir: 'Corrige', ordenar: 'Ordena' };
  const TIPO_TXT = { prensa: ['📰', 'Prensa'], noticia: ['🗞', 'Noticia'], divulgacion: ['💡', 'Divulgación'], enciclopedia: ['📚', 'Enciclopedia'] };
  const ORDEN_TIPO = { prensa: 0, noticia: 1, divulgacion: 2, enciclopedia: 3 };
  const LONG = [['corto', 'Corto', '≈150 palabras'], ['estandar', 'Estándar', '≈400'], ['largo', 'Largo', '≈800'], ['completo', 'Completo', 'todo el texto']];
  const VOZ = { fr: 'fr-FR', en: 'en-GB' };
  const IDI_TX = { es: 'castellano', en: 'inglés', fr: 'francés', auto: 'idioma automático' };
  const VELOCIDADES = [0.75, 0.85, 0.95, 1, 1.1, 1.2];

  // Textos propios de la app (lo que el panel no tiene), en las dos lenguas estudiadas; el resto, en media/i18n-idiomas.js
  const APP_TR = {
    en: {
      'Cambios de prueba: no se guardan (esta versión de la app solo lee).': 'Test changes: they are not saved (this version of the app only reads).',
      Deshacer: 'Undo',
      'sigue en VS Code': 'still in VS Code',
      '{0} sigue en VS Code (Panel Oposición › Idiomas).': '{0} is still in VS Code (Panel Oposición › Idiomas).',
      'Perfil': 'Profile',
      'Biblioteca': 'Library',
      'Textos para leer o escuchar y resumir': 'Texts to read or listen to and summarise',
      'Leyendo tus idiomas…': 'Reading your languages…',
      'Aún no tienes perfil de idiomas: créalo en VS Code (Panel Oposición › Idiomas). La app lo leerá de tu carpeta TCEE.': 'You have no language profile yet: create it in VS Code (Panel Oposición › Idiomas). The app will read it from your TCEE folder.',
      'Falta el paquete de idiomas (TCEE/idiomas). Se descarga con «Sincronizar» en VS Code.': 'The language package (TCEE/idiomas) is missing. It is downloaded with «Sincronizar» in VS Code.',
      'Grabar, subir audio, transcribir, identificar voces y corregir la transcripción siguen en VS Code.': 'Recording, uploading audio, transcribing, identifying voices and correcting the transcription are still in VS Code.',
      'El audio de esta clase no está en este Mac.': 'The audio of this class is not on this Mac.',
      'Para escuchar las clases hay que actualizar la app: en VS Code, tarea «Instalar o actualizar la app TCEE».': 'To listen to classes, update the app: in VS Code, task «Instalar o actualizar la app TCEE».',
      'Comparar con el resumen modelo': 'Compare with the model summary',
      'Resumen modelo': 'Model summary',
      'El resumen modelo solo está con el texto completo.': 'The model summary is only available with the full text.',
      'La corrección del resumen (LanguageTool y el modelo local) sigue en VS Code. Aquí, compáralo con el modelo y mira lo copiado del texto.': 'The summary correction (LanguageTool and the local model) is still in VS Code. Here, compare it with the model and check what you copied from the text.',
      'Copiado del texto (5 palabras seguidas o más):': 'Copied from the text (5 or more words in a row):',
      'Nada copiado del texto: bien.': 'Nothing copied from the text: good.',
      'Seguir': 'Continue',
      'La voz es la del sistema (la neuronal de Piper sigue en VS Code).': 'The voice is the system one (the Piper neural voice is still in VS Code).',
      'Este Mac no tiene voz del sistema para leer el texto.': 'This Mac has no system voice to read the text.',
      'Frase {0} de {1}': 'Sentence {0} of {1}',
      'Frase anterior': 'Previous sentence',
      'He terminado de escuchar': 'I have finished listening',
      'Valóralo tú: compara con la respuesta modelo.': 'Assess it yourself: compare with the model answer.',
      'Aún no hay clases de este idioma.': 'There are no classes for this language yet.',
      'Abrir': 'Open',
      'Clase guardada (de prueba).': 'Class saved (test).',
      'Sesión terminada (de prueba): no se guarda.': 'Session finished (test): it is not saved.',
      'Tu nivel cambiado a {0} (de prueba).': 'Your level changed to {0} (test).',
      'Sin errores pendientes en este idioma.': 'No pending errors in this language.',
      'Cargando la ficha…': 'Loading the card…',
      'Error quitado del cuaderno (de prueba).': 'Error removed from the notebook (test).',
      'Notas (de prueba: no se guardan)': 'Notes (test: not saved)',
      'Vista previa del fichero': 'File preview',
      'Este fichero no se puede ver aquí.': 'This file cannot be shown here.',
      'Lo hecho con los textos': 'What you have done with the texts',
      'Ver el texto': 'Show the text',
      'Ocultar el texto': 'Hide the text',
      // 7/12/2026: perfiles, clases, grabador y «Corregir», de prueba
      '(de prueba)': '(test)',
      '(en Mis escritos)': '(in My writing)',
      'Aquí es de prueba: tu carpeta no se toca.': 'Here it is a test: your folder is not touched.',
      'En VS Code, su carpeta (audio, ficheros y transcripción) iría a la Papelera del Mac.': 'In VS Code, its folder (audio, files and transcript) would go to the Mac’s Bin.',
      'Audio añadido (de prueba): se escucha desde la memoria y no se guarda.': 'Audio added (test): it plays from memory and is not saved.',
      'Audio quitado (de prueba): tu carpeta no se toca.': 'Audio removed (test): your folder is not touched.',
      'Clase creada (de prueba): no se guarda.': 'Class created (test): it is not saved.',
      'Clase de prueba quitada.': 'Test class removed.',
      'Clase eliminada (de prueba): tu carpeta no se toca.': 'Class deleted (test): your folder is not touched.',
      'Corregida (de prueba)': 'Corrected (test)',
      'Corregir la transcripción (doble clic en una palabra) sigue en VS Code.': 'Correcting the transcription (double-click a word) is still in VS Code.',
      'Crear un perfil de prueba': 'Create a test profile',
      'De prueba: grabar no graba nada; un audio subido se escucha desde la memoria; transcribir e identificar voces enseñan su avance, pero no cambian nada.': 'Test: recording records nothing; an uploaded audio plays from memory; transcribing and identifying voices show their progress but change nothing.',
      'De prueba: la clase vive en la memoria de la app y no se guarda.': 'Test: the class lives in the app’s memory and is not saved.',
      'El modelo local sigue en VS Code: valora tú las ideas y la rúbrica.': 'The local model is still in VS Code: assess the ideas and the rubric yourself.',
      'En VS Code, Word, RTF, Pages o HTML se pasan a texto al añadirlos; aquí, de prueba, no se pueden ver.': 'In VS Code, Word, RTF, Pages or HTML files are turned into text when added; here, in this test, they cannot be shown.',
      'Ficheros añadidos (de prueba): no se guardan.': 'Files added (test): they are not saved.',
      'Fuera de la cola: queda pendiente.': 'Out of the queue: it stays pending.',
      'Grabación de prueba': 'Test recording',
      'Grabación de prueba de {0}: no hay audio ni transcripción (la app todavía no graba).': 'Test recording of {0}: there is no audio or transcription (the app does not record yet).',
      'Grabación de prueba: no hay sonido (la app todavía no graba).': 'Test recording: there is no sound (the app does not record yet).',
      'Grabación descartada.': 'Recording discarded.',
      'Grabación terminada (de prueba): no hay sonido; la app todavía no graba.': 'Recording finished (test): there is no sound; the app does not record yet.',
      'Hay otra identificación de voces en marcha.': 'Another voice identification is running.',
      'Identificando voces…': 'Identifying voices…',
      'La transcripción y la valoración de prueba no tienen contenido: la app todavía no graba. Las de verdad, en VS Code.': 'The test transcription and assessment have no content: the app does not record yet. The real ones are in VS Code.',
      'LanguageTool sigue en VS Code: sin corrección gramatical automática en la app.': 'LanguageTool is still in VS Code: no automatic grammar check in the app.',
      'Perfil de prueba «{0}»: creado aquí, no se guarda.': 'Test profile «{0}»: created here, not saved.',
      'Quitar de la cola': 'Remove from the queue',
      'Se creó aquí y no está en tu carpeta.': 'It was created here and is not in your folder.',
      'Se está grabando otra clase: «{0}».': 'Another class is being recorded: «{0}».',
      'Sin grabaciones: en cada paso oral se puede grabar (vista previa: la app todavía no usa el micrófono).': 'No recordings: each oral step can be recorded (preview: the app does not use the microphone yet).',
      'Valorarlo con la rúbrica': 'Assess it with the rubric',
      'Vista previa: la app todavía no usa el micrófono; practica en voz alta con el reloj.': 'Preview: the app does not use the microphone yet; practise out loud with the clock.',
      'Vista previa: no se graba nada (la app todavía no usa el micrófono).': 'Preview: nothing is recorded (the app does not use the microphone yet).',
      'Vista previa: «Corregir mi resumen» enseña sus pasos y comprueba que trata del texto; LanguageTool y el modelo local siguen en VS Code.': 'Preview: «Correct my summary» shows its steps and checks that it is about the text; LanguageTool and the local model are still in VS Code.',
      'Vista previa: «Corregir» enseña sus pasos, pero LanguageTool y el modelo local siguen en VS Code; luego lo valoras tú con la rúbrica y el texto modelo.': 'Preview: «Correct» shows its steps, but LanguageTool and the local model are still in VS Code; then you assess it with the rubric and the model text.',
      'corregida (de prueba)': 'corrected (test)',
      'de prueba': 'test',
      'en cola': 'queued',
      'prueba': 'test',
      'transcribiendo': 'transcribing',
      '«{0}»: la app no puede leer su sonido; no se añade.': '«{0}»: the app cannot read its sound; it is not added.',
      '¿Quitar la clase de prueba «{0}»?': 'Remove the test class «{0}»?',
      '2 voces': '2 voices',
      '3 voces': '3 voices',
      '4 voces': '4 voices',
      'grabado (de prueba)': 'recorded (test)',
      'documento': 'document',
    },
    fr: {
      'Cambios de prueba: no se guardan (esta versión de la app solo lee).': 'Modifications d’essai : elles ne sont pas enregistrées (cette version de l’app ne fait que lire).',
      Deshacer: 'Annuler',
      'sigue en VS Code': 'toujours dans VS Code',
      '{0} sigue en VS Code (Panel Oposición › Idiomas).': '{0} reste dans VS Code (Panel Oposición › Idiomas).',
      'Perfil': 'Profil',
      'Biblioteca': 'Bibliothèque',
      'Textos para leer o escuchar y resumir': 'Des textes à lire ou à écouter, puis à résumer',
      'Leyendo tus idiomas…': 'Lecture de vos langues…',
      'Aún no tienes perfil de idiomas: créalo en VS Code (Panel Oposición › Idiomas). La app lo leerá de tu carpeta TCEE.': 'Vous n’avez pas encore de profil de langues : créez-le dans VS Code (Panel Oposición › Idiomas). L’app le lira dans votre dossier TCEE.',
      'Falta el paquete de idiomas (TCEE/idiomas). Se descarga con «Sincronizar» en VS Code.': 'Le paquet de langues (TCEE/idiomas) manque. Il se télécharge avec « Sincronizar » dans VS Code.',
      'Grabar, subir audio, transcribir, identificar voces y corregir la transcripción siguen en VS Code.': 'Enregistrer, importer l’audio, transcrire, identifier les voix et corriger la transcription restent dans VS Code.',
      'El audio de esta clase no está en este Mac.': 'L’audio de ce cours n’est pas sur ce Mac.',
      'Para escuchar las clases hay que actualizar la app: en VS Code, tarea «Instalar o actualizar la app TCEE».': 'Pour écouter les cours, mettez l’app à jour : dans VS Code, tâche « Instalar o actualizar la app TCEE ».',
      'Comparar con el resumen modelo': 'Comparer avec le résumé modèle',
      'Resumen modelo': 'Résumé modèle',
      'El resumen modelo solo está con el texto completo.': 'Le résumé modèle n’existe qu’avec le texte complet.',
      'La corrección del resumen (LanguageTool y el modelo local) sigue en VS Code. Aquí, compáralo con el modelo y mira lo copiado del texto.': 'La correction du résumé (LanguageTool et le modèle local) reste dans VS Code. Ici, comparez-le au modèle et regardez ce que vous avez recopié du texte.',
      'Copiado del texto (5 palabras seguidas o más):': 'Recopié du texte (5 mots à la suite ou plus) :',
      'Nada copiado del texto: bien.': 'Rien de recopié du texte : bien.',
      'Seguir': 'Continuer',
      'La voz es la del sistema (la neuronal de Piper sigue en VS Code).': 'La voix est celle du système (la voix neuronale de Piper reste dans VS Code).',
      'Este Mac no tiene voz del sistema para leer el texto.': 'Ce Mac n’a pas de voix système pour lire le texte.',
      'Frase {0} de {1}': 'Phrase {0} sur {1}',
      'Frase anterior': 'Phrase précédente',
      'He terminado de escuchar': 'J’ai fini d’écouter',
      'Valóralo tú: compara con la respuesta modelo.': 'Évaluez-vous : comparez avec la réponse modèle.',
      'Aún no hay clases de este idioma.': 'Pas encore de cours pour cette langue.',
      'Abrir': 'Ouvrir',
      'Clase guardada (de prueba).': 'Cours enregistré (à l’essai).',
      'Sesión terminada (de prueba): no se guarda.': 'Séance terminée (à l’essai) : elle n’est pas enregistrée.',
      'Tu nivel cambiado a {0} (de prueba).': 'Votre niveau est passé à {0} (à l’essai).',
      'Sin errores pendientes en este idioma.': 'Aucune erreur en attente dans cette langue.',
      'Cargando la ficha…': 'Chargement de la fiche…',
      'Error quitado del cuaderno (de prueba).': 'Erreur retirée du cahier (à l’essai).',
      'Notas (de prueba: no se guardan)': 'Notes (à l’essai : non enregistrées)',
      'Vista previa del fichero': 'Aperçu du fichier',
      'Este fichero no se puede ver aquí.': 'Ce fichier ne peut pas être affiché ici.',
      'Lo hecho con los textos': 'Ce que vous avez fait avec les textes',
      'Ver el texto': 'Voir le texte',
      'Ocultar el texto': 'Masquer le texte',
      // 7/12/2026: perfiles, clases, grabador y «Corregir», de prueba
      '(de prueba)': '(essai)',
      '(en Mis escritos)': '(dans Mes écrits)',
      'Aquí es de prueba: tu carpeta no se toca.': 'Ici, c’est un essai : votre dossier n’est pas modifié.',
      'En VS Code, su carpeta (audio, ficheros y transcripción) iría a la Papelera del Mac.': 'Dans VS Code, son dossier (audio, fichiers et transcription) irait dans la Corbeille du Mac.',
      'Audio añadido (de prueba): se escucha desde la memoria y no se guarda.': 'Audio ajouté (essai) : il s’écoute depuis la mémoire et n’est pas enregistré.',
      'Audio quitado (de prueba): tu carpeta no se toca.': 'Audio retiré (essai) : votre dossier n’est pas modifié.',
      'Clase creada (de prueba): no se guarda.': 'Cours créé (essai) : il n’est pas enregistré.',
      'Clase de prueba quitada.': 'Cours d’essai retiré.',
      'Clase eliminada (de prueba): tu carpeta no se toca.': 'Cours supprimé (essai) : votre dossier n’est pas modifié.',
      'Corregida (de prueba)': 'Corrigé (essai)',
      'Corregir la transcripción (doble clic en una palabra) sigue en VS Code.': 'Corriger la transcription (double clic sur un mot) reste dans VS Code.',
      'Crear un perfil de prueba': 'Créer un profil d’essai',
      'De prueba: grabar no graba nada; un audio subido se escucha desde la memoria; transcribir e identificar voces enseñan su avance, pero no cambian nada.': 'Essai : enregistrer n’enregistre rien ; un audio importé s’écoute depuis la mémoire ; transcrire et identifier les voix montrent leur avancement, mais ne changent rien.',
      'De prueba: la clase vive en la memoria de la app y no se guarda.': 'Essai : le cours vit dans la mémoire de l’app et n’est pas enregistré.',
      'El modelo local sigue en VS Code: valora tú las ideas y la rúbrica.': 'Le modèle local reste dans VS Code : évaluez vous-même les idées et la grille.',
      'En VS Code, Word, RTF, Pages o HTML se pasan a texto al añadirlos; aquí, de prueba, no se pueden ver.': 'Dans VS Code, les fichiers Word, RTF, Pages ou HTML sont convertis en texte à l’ajout ; ici, en essai, ils ne peuvent pas être affichés.',
      'Ficheros añadidos (de prueba): no se guardan.': 'Fichiers ajoutés (essai) : ils ne sont pas enregistrés.',
      'Fuera de la cola: queda pendiente.': 'Retiré de la file : il reste en attente.',
      'Grabación de prueba': 'Enregistrement d’essai',
      'Grabación de prueba de {0}: no hay audio ni transcripción (la app todavía no graba).': 'Enregistrement d’essai de {0} : il n’y a ni audio ni transcription (l’app n’enregistre pas encore).',
      'Grabación de prueba: no hay sonido (la app todavía no graba).': 'Enregistrement d’essai : il n’y a pas de son (l’app n’enregistre pas encore).',
      'Grabación descartada.': 'Enregistrement abandonné.',
      'Grabación terminada (de prueba): no hay sonido; la app todavía no graba.': 'Enregistrement terminé (essai) : il n’y a pas de son ; l’app n’enregistre pas encore.',
      'Hay otra identificación de voces en marcha.': 'Une autre identification des voix est en cours.',
      'Identificando voces…': 'Identification des voix…',
      'La transcripción y la valoración de prueba no tienen contenido: la app todavía no graba. Las de verdad, en VS Code.': 'La transcription et l’évaluation d’essai n’ont pas de contenu : l’app n’enregistre pas encore. Les vraies sont dans VS Code.',
      'LanguageTool sigue en VS Code: sin corrección gramatical automática en la app.': 'LanguageTool reste dans VS Code : pas de correction grammaticale automatique dans l’app.',
      'Perfil de prueba «{0}»: creado aquí, no se guarda.': 'Profil d’essai « {0} » : créé ici, non enregistré.',
      'Quitar de la cola': 'Retirer de la file',
      'Se creó aquí y no está en tu carpeta.': 'Il a été créé ici et n’est pas dans votre dossier.',
      'Se está grabando otra clase: «{0}».': 'Un autre cours est en cours d’enregistrement : « {0} ».',
      'Sin grabaciones: en cada paso oral se puede grabar (vista previa: la app todavía no usa el micrófono).': 'Aucun enregistrement : chaque étape orale peut être enregistrée (aperçu : l’app n’utilise pas encore le micro).',
      'Valorarlo con la rúbrica': 'L’évaluer avec la grille',
      'Vista previa: la app todavía no usa el micrófono; practica en voz alta con el reloj.': 'Aperçu : l’app n’utilise pas encore le micro ; entraînez-vous à voix haute avec le chronomètre.',
      'Vista previa: no se graba nada (la app todavía no usa el micrófono).': 'Aperçu : rien n’est enregistré (l’app n’utilise pas encore le micro).',
      'Vista previa: «Corregir mi resumen» enseña sus pasos y comprueba que trata del texto; LanguageTool y el modelo local siguen en VS Code.': 'Aperçu : « Corriger mon résumé » montre ses étapes et vérifie qu’il porte sur le texte ; LanguageTool et le modèle local restent dans VS Code.',
      'Vista previa: «Corregir» enseña sus pasos, pero LanguageTool y el modelo local siguen en VS Code; luego lo valoras tú con la rúbrica y el texto modelo.': 'Aperçu : « Corriger » montre ses étapes, mais LanguageTool et le modèle local restent dans VS Code ; ensuite, vous l’évaluez avec la grille et le texte modèle.',
      'corregida (de prueba)': 'corrigé (essai)',
      'de prueba': 'essai',
      'en cola': 'en file',
      'prueba': 'essai',
      'transcribiendo': 'transcription',
      '«{0}»: la app no puede leer su sonido; no se añade.': '« {0} » : l’app ne peut pas lire son son ; il n’est pas ajouté.',
      '¿Quitar la clase de prueba «{0}»?': 'Retirer le cours d’essai « {0} » ?',
      '2 voces': '2 voix',
      '3 voces': '3 voix',
      '4 voces': '4 voix',
      'grabado (de prueba)': 'enregistré (essai)',
      'documento': 'document',
    },
  };

  // ---------------------------------------------------------------- estado
  let principal = null;
  let M = null;              // módulos del panel: {I (idiomas.js), X (idiomasTextos.js), tr}
  let B = null;              // lo leído del perfil: {perfiles, dir, perfil, regs, errores, sesiones, anotaciones, revision, miDicc, textos}
  let cargando = null;
  const paquetes = new Map();   // `${l}|${modo}` → promesa de {materias, conFicha, titulos}
  const fichas = new Map();     // `${l}|${modo}|${id}` → ficha
  const st = Object.assign({ lengua: 'en', bloque: 'gramatica', nivelVista: {}, bib: { nivel: '', campo: '', tipo: '', hechos: 'todos' }, modo: 'lectura', plegada: false, conf: { longitud: 'estandar', preguntas: true, resumen: true } },
    guardado().leer('idiomas', {}));
  // lo que recuerdan las partes (cajón, verbos, filtros…) va en st.mas
  const recordar = () => guardado().poner('idiomas', { lengua: st.lengua, bloque: st.bloque, nivelVista: st.nivelVista, bib: st.bib, modo: st.modo, plegada: st.plegada, conf: st.conf, mas: st.mas });
  st.mas = st.mas || {};
  let vista = 'inicio';
  let fichaAbierta = null;     // {l, f}
  let S = null;                // sesión de práctica en curso
  let FIN = null;              // resultado de la última sesión
  let K = { lista: null, clase: null, tx: [], audio: null, wActual: -1, desplazadoA: 0 };   // clases
  let BIB = null;              // biblioteca leída: {l, modo, textos, recomendado, nivel}
  let TX = null;               // texto en curso (lectura o escucha)
  // Perfiles de prueba (Ajustes › Idiomas, 7/12/2026): los creados aquí y los de la carpeta que se han quitado, en memoria (la carpeta no
  // se toca); activo: el de prueba elegido en esta sesión (no se recuerda al cerrar la app, a diferencia de los de verdad)
  const PERFILES = { prueba: [], fuera: new Set(), activo: null };
  const esPerfilPrueba = (d) => PERFILES.prueba.some((p) => p.dir === d);
  // de prueba: nada de esto se guarda (anotaciones y miDicc: la copia entera cuando cambian; verbos: lo practicado; escritos: id → escrito)
  const PR = { perfil: null, regs: {}, errores: null, sesiones: [], textos: {}, clases: new Map(), clasesFuera: new Set(), anotaciones: null, miDicc: null, verbos: {}, escritos: new Map() };
  const hayPrueba = () => !!(PR.perfil || Object.keys(PR.regs).length || PR.errores || PR.sesiones.length || Object.keys(PR.textos).length || PR.clases.size || PR.clasesFuera.size
    || PR.anotaciones || PR.miDicc || Object.keys(PR.verbos).length || PR.escritos.size);
  // las partes de idiomasPersonal.js, idiomasVerbos.js e idiomasExpresion.js (se crean al abrir la pantalla por primera vez)
  let EXT = null;

  // Audio de las clases (fuera de la página: repintar no lo corta) y voz del sistema para leer textos
  const AUDK = new Audio();
  AUDK.preload = 'metadata';

  // ---------------------------------------------------------------- utilidades
  const perfil = () => PR.perfil || (B && B.perfil);
  const valida = (l) => l === 'en' || l === 'fr';
  const lenguas = () => { const p = perfil(); return p ? ['en', p.segundo || 'fr'] : ['en']; };
  const lengua = () => (lenguas().includes(st.lengua) ? st.lengua : 'en');
  const idiomaUI = () => {
    const p = perfil();
    if (!p) return 'es';   // sin perfil (ninguno en la carpeta, o eliminado de prueba): en castellano, como Ajustes
    return p.ajustes && p.ajustes.idiomaFichas === 'es' ? 'es' : lengua();
  };
  const enL = () => idiomaUI() !== 'es';
  const L = () => T[idiomaUI()] || T.es;
  const loc = () => L().loc;
  const relleno = (s, a) => (a || []).reduce((x, v, i) => x.split(`{${i}}`).join(v == null ? '' : String(v)), s);
  /** Texto de la interfaz en la lengua del panel (clave: el texto en castellano, como en el panel) */
  function ui(s, ...a) {
    const lg = idiomaUI();
    if (lg !== 'es' && APP_TR[lg] && Object.prototype.hasOwnProperty.call(APP_TR[lg], s)) return relleno(APP_TR[lg][s], a);
    return M ? M.tr(lg, s, a) : relleno(s, a);
  }
  const nomL = (k) => ui({ en: 'Inglés', fr: 'Francés' }[k] || k);
  const nivelDecl = (l) => (((perfil() || {}).idiomas || {})[l] || {}).nivel || 'B1';
  const nivelVista = (l) => st.nivelVista[l] || nivelDecl(l);
  const tituloDe = (m) => (enL() ? (m.titulo_l || m.titulo_es || m.titulo) : (m.titulo_es || m.titulo));
  const descDe = (m) => (enL() ? (m.descripcion_larga_l || m.descripcion_l || m.descripcion_es || m.descripcion) : (m.descripcion_larga_es || m.descripcion_es || m.descripcion));
  const fechaCorta = (iso, lc) => new Date(iso).toLocaleDateString(lc || loc(), { day: 'numeric', month: 'short' });
  const fechaLarga = (iso) => new Date(iso).toLocaleDateString(loc(), { weekday: 'long', day: 'numeric', month: 'long' });
  const dos = (n) => String(n).padStart(2, '0');
  const reloj = (seg) => { seg = Math.max(0, Math.round(seg || 0)); const h = Math.floor(seg / 3600); return h ? `${h}:${dos(Math.floor(seg / 60) % 60)}:${dos(seg % 60)}` : `${Math.floor(seg / 60)}:${dos(seg % 60)}`; };
  const palabras = (s) => String(s || '').split(/\s+/).filter(Boolean).length;
  const nPal = (n) => (n === 1 ? ui('{0} palabra', n) : ui('{0} palabras', n));
  const normal = (x) => String(x || '').toLowerCase().replace(/[’']/g, "'").replace(/\s+/g, ' ').replace(/[.!?]+$/, '').trim();
  async function enParalelo(xs, n, f) {
    let i = 0;
    const t = async () => { while (i < xs.length) { const x = xs[i++]; await f(x); } };
    await Promise.all(Array.from({ length: Math.min(n, xs.length) }, t));
  }
  // botón «ES»: la traducción al castellano, oculta, con la interfaz en la lengua estudiada (como el panel)
  const btnEs = () => `<button type="button" class="idi-es-btn" data-es-ver title="${esc(ui('Ver u ocultar la traducción al castellano'))}">ES</button>`;
  const ocultaEs = (t, tag = 'span', clase = '') => `<${tag} class="idi-es idi-es-oculta ${clase}">${esc(t)}</${tag}>`;
  const sigEs = (defL, es) => (enL() ? `${defL ? `${esc(defL)} ` : ''}${es ? `<span class="idi-es">${esc(es)}</span>` : ''}` : esc(es));

  // ---------------------------------------------------------------- datos
  async function cargarBase() {
    const [I, i18n] = await Promise.all([
      window.Modulos.cargar('main/extension/idiomas.js'),
      window.Modulos.cargar('main/extension/media/i18n-idiomas.js'),
    ]);
    // idiomasTextos.js usa lookbehind en sus expresiones regulares: un WebKit anterior a Safari 16.4 no lo lee (APP.md §5); entonces,
    // las tres reglas que hacen falta aquí, copiadas (textosLocal)
    let X = null;
    try { X = await window.Modulos.cargar('main/extension/idiomasTextos.js'); } catch { X = null; }
    M = { I, X: X || textosLocal(I), tr: i18n.tr };
    const raiz = await window.Datos.lista('');
    const perfiles = [];
    await Promise.all(raiz.filter((e) => e.carpeta && e.nombre.startsWith('idiomas-') && !PERFILES.fuera.has(e.nombre)).map(async (e) => {
      const p = await window.Datos.json(`${e.nombre}/perfil.json`);
      if (p) perfiles.push({ dir: e.nombre, nombre: p.nombre || e.nombre.slice(8), perfil: p });
    }));
    for (const p of PERFILES.prueba) perfiles.push({ dir: p.dir, nombre: p.nombre, perfil: p.perfil, prueba: true });
    perfiles.sort((a, b) => a.dir.localeCompare(b.dir));
    const hayPaquete = raiz.some((e) => e.carpeta && e.nombre === 'idiomas');
    if (!perfiles.length) return { error: 'perfil', hayPaquete };
    const elegido = perfiles.find((p) => p.dir === PERFILES.activo) || perfiles.find((p) => p.dir === guardado().leer('idiomasPerfil', null)) || perfiles[0];
    return { ...(await leerPerfil(elegido.dir)), perfiles, hayPaquete };
  }
  /** Copia de recortar, extensionResumen y copiado de idiomasTextos.js, por si este no se puede cargar (WebKit antiguo) */
  function textosLocal(I) {
    const LONGITUDES = { corto: 150, estandar: 400, largo: 800, completo: Infinity };
    const pal = (s) => String(s || '').split(/\s+/).filter(Boolean).length;
    const parrafosPara = (ps, longitud) => {
      const meta = typeof longitud === 'number' ? longitud : (LONGITUDES[longitud] || LONGITUDES.estandar);
      let total = 0, k = 0;
      for (const p of ps) { const n = pal(p); if (k && total + n > meta * 1.15) break; total += n; k += 1; if (total >= meta * 0.9) break; }
      return Math.max(1, k);
    };
    const recortar = (t, longitud) => {
      const k = parrafosPara(t.parrafos || [], longitud), entero = k >= (t.parrafos || []).length;
      return { k, entero, parrafos: t.parrafos.slice(0, k), palabras: t.parrafos.slice(0, k).reduce((a, p) => a + pal(p), 0),
        preguntas: (t.preguntas || []).filter((p) => (p.parrafo || 0) < k), ideas: (t.ideas_clave || []).filter((x) => (x.parrafos || [0]).some((i) => i < k)),
        glosario: (t.glosario || []).filter((g) => (g.parrafo || 0) < k), resumenModelo: entero ? t.resumen_modelo || '' : '' };
    };
    const extensionResumen = (n) => { const min = Math.max(60, Math.round(n * 0.2 / 10) * 10); return [min, Math.max(min + 40, Math.min(400, Math.round(n * 0.3 / 10) * 10))]; };
    const tokens = (s) => String(s || '').replace(/[’`]/g, "'").split(/\s+/).map((w) => w.trim()).filter((w) => /[\p{L}\p{N}]/u.test(w));
    const clave = (w) => I.normalizar(w).replace(/^[«"'(\[¿¡]+|[»"'),.;:!?\]…]+$/g, '');
    const copiado = (texto, resumen, minimo = 5) => {
      const T0 = tokens(texto).map(clave), R = tokens(resumen), Rk = R.map(clave), grams = new Set();
      for (let i = 0; i + minimo <= T0.length; i++) grams.add(T0.slice(i, i + minimo).join(' '));
      const marcado = new Array(R.length).fill(false);
      for (let i = 0; i + minimo <= Rk.length; i++) if (grams.has(Rk.slice(i, i + minimo).join(' '))) for (let j = i; j < i + minimo; j++) marcado[j] = true;
      const trozos = []; let cur = [];
      R.forEach((w, i) => { if (marcado[i]) cur.push(w); else if (cur.length) { trozos.push(cur.join(' ')); cur = []; } });
      if (cur.length) trozos.push(cur.join(' '));
      return { fragmentos: trozos, proporcion: R.length ? marcado.filter(Boolean).length / R.length : 0 };
    };
    return { recortar, extensionResumen, copiado };
  }
  /** Un JSON del perfil que puede no existir aún (un perfil recién creado no tiene errores ni sesiones): null, sin ruido */
  async function jsonOpcional(r) {
    const t = await window.Datos.texto(r, { opcional: true });
    if (t == null) return null;
    try { return JSON.parse(t); } catch { return null; }
  }
  async function leerPerfil(dir) {
    const pp = PERFILES.prueba.find((p) => p.dir === dir);
    if (pp) return { dir, perfil: pp.perfil, regs: {}, errores: [], sesiones: [], anotaciones: {}, revision: [], miDicc: [], textos: {}, verbos: {}, prueba: true };
    const [perfilJ, regs, errores, ses, anot, rev, dicc, textos, verbos] = await Promise.all([
      window.Datos.json(`${dir}/perfil.json`),
      jsonOpcional(`${dir}/materias.json`),
      jsonOpcional(`${dir}/errores.json`),
      window.Datos.texto(`${dir}/sesiones.jsonl`, { opcional: true }),
      jsonOpcional(`${dir}/anotaciones.json`),
      jsonOpcional(`${dir}/revision.json`),
      jsonOpcional(`${dir}/diccionario.json`),
      jsonOpcional(`${dir}/textos.json`),
      jsonOpcional(`${dir}/verbos.json`),
    ]);
    const sesiones = String(ses || '').split('\n').filter(Boolean).map((x) => { try { return JSON.parse(x); } catch { return null; } }).filter(Boolean);
    return { dir, perfil: perfilJ, regs: regs || {}, errores: Array.isArray(errores) ? errores : [], sesiones, anotaciones: anot || {},
      revision: Array.isArray(rev) ? rev : [], miDicc: Array.isArray(dicc) ? dicc : [], textos: textos || {}, verbos: verbos || {} };
  }
  async function asegurarBase() {
    if (B) return B;
    cargando = cargando || cargarBase().catch((e) => ({ error: 'fallo', mensaje: e.message || String(e) }));
    const r = await cargando;
    if (r.error) { cargando = null; return r; }
    B = r;
    if (!lenguas().includes(st.lengua)) st.lengua = 'en';
    return B;
  }

  // Sin perfil (B a null: se acaba de eliminar el único, de prueba), vacíos: lo que se estuviera pintando a medias no falla
  const regs = () => ({ ...(B && B.regs), ...PR.regs });
  const errores = () => PR.errores || (B ? B.errores : []);
  const sesiones = () => [...(B ? B.sesiones : []), ...PR.sesiones];
  const textosHechos = () => ({ ...(B && B.textos), ...PR.textos });
  const anotaciones = () => PR.anotaciones || (B ? B.anotaciones : {});
  const miDicc = () => PR.miDicc || (B ? B.miDicc : []);
  const statsVerbos = () => ({ ...(B && B.verbos), ...PR.verbos });

  // ---------------------------------------------------------------- motor: buscar, definir y los verbos de idiomasPanel.js, tal cual
  // idiomasPanel.js lee con el fs de Node, síncrono: aquí lee de FSV, un fs de solo lectura en memoria con los ficheros que necesita
  // cada función, traídos antes por /datos. Solo se llaman funciones que leen (buscar, definirConLema, verbosInicio, verbosBuscar,
  // verbosSesion); lo que el panel guarda (Mi diccionario, anotaciones, verbos practicados) se hace en las partes, en memoria.
  const RAIZ = '/TCEE';
  const FSV = { f: new Map(), dinamicos: new Map(), dirs: new Map(), pedidos: new Map(), faltan: new Set() };
  const sinFichero = (p) => { FSV.faltan.add(p); return Object.assign(new Error(`ENOENT: ${p}`), { code: 'ENOENT' }); };
  const hayFichero = (p) => FSV.dinamicos.has(p) || (FSV.f.has(p) && FSV.f.get(p) != null);
  const soloLee = () => { throw new Error('La app solo lee.'); };
  const fsv = {
    readFileSync(p) { if (FSV.dinamicos.has(p)) return FSV.dinamicos.get(p)(); if (hayFichero(p)) return FSV.f.get(p); throw sinFichero(p); },
    statSync(p) { const f = hayFichero(p); if (!f && !FSV.dirs.has(p)) throw sinFichero(p); return { mtimeMs: 1, isFile: () => f, isDirectory: () => !f }; },
    existsSync(p) { return hayFichero(p) || FSV.dirs.has(p); },
    readdirSync(p) { if (!FSV.dirs.has(p)) throw sinFichero(p); return FSV.dirs.get(p).slice(); },
    writeFileSync: soloLee, appendFileSync: soloLee, renameSync: soloLee, mkdirSync: soloLee,
  };
  const pathv = {
    sep: '/',
    join: (...xs) => { const abs = String(xs[0] || '').startsWith('/'), out = []; for (const s of xs.join('/').split('/')) { if (!s || s === '.') continue; if (s === '..') out.pop(); else out.push(s); } return (abs ? '/' : '') + out.join('/'); },
    dirname: (p) => p.slice(0, Math.max(0, p.lastIndexOf('/'))) || '/',
    basename: (p, ext) => { const b = p.slice(p.lastIndexOf('/') + 1); return ext && b.endsWith(ext) ? b.slice(0, -ext.length) : b; },
    extname: (p) => { const b = p.slice(p.lastIndexOf('/') + 1), i = b.lastIndexOf('.'); return i > 0 ? b.slice(i) : ''; },
  };
  /** Trae a FSV ficheros de la carpeta TCEE (rutas relativas); los que no existen quedan como ausentes */
  function traer(rutas) {
    return Promise.all(rutas.map((r) => {
      const p = `${RAIZ}/${r}`;
      if (!FSV.pedidos.has(p)) FSV.pedidos.set(p, window.Datos.texto(r, { opcional: true }).then((t) => { FSV.f.set(p, t); }));
      return FSV.pedidos.get(p);
    }));
  }
  let MOTOR = null;
  function motor() {
    if (!MOTOR) {
      MOTOR = (async () => {
        const mod = await window.Modulos.cargar('main/extension/idiomasPanel.js', { fs: fsv, path: pathv });
        const d = B.dir;
        FSV.dirs.set(RAIZ, [d]);   // solo el perfil abierto
        // el perfil y lo practicado de los verbos, como están ahora (con los cambios de prueba)
        FSV.dinamicos.set(`${RAIZ}/${d}/perfil.json`, () => JSON.stringify(perfil()));
        FSV.dinamicos.set(`${RAIZ}/${d}/verbos.json`, () => JSON.stringify(statsVerbos()));
        return mod.crearIdiomas({ raiz: () => RAIZ, globalState: { get: () => d, update() {} } });
      })().catch((e) => { MOTOR = null; throw e; });
    }
    return MOTOR;
  }
  const CONJ = ['grupo1', 'grupo2', 'grupo3', 'irregulares', 'compuestos'];
  // ficheros que lee cada función (definiciones.json, solo con la interfaz en la lengua estudiada: son 6–11 MB)
  const necesita = {
    dicc: (l) => [`idiomas/${l}/diccionario.json`, ...(enL() ? [`idiomas/${l}/definiciones.json`] : []), ...(l === 'fr' ? ['idiomas/fr/verbos.json'] : [])],
    verbos: () => ['idiomas/fr/verbos.json', 'idiomas/fr/diccionario.json', ...CONJ.flatMap((n) => [`idiomas/fr/conjugacion/${n}.json`, `idiomas/fr/lengua/conjugacion/${n}.json`])],
  };
  const Motor = {
    /** Diccionario bilingüe: {resultados, fuente} o {falta: true} */
    async buscar(m) { await traer(necesita.dicc(m.lengua)); return (await motor()).buscar(m); },
    /** Definición de una palabra o expresión (o de su forma base): {definicion, lema, definicion_l?} */
    async definir(m) { await traer(necesita.dicc(m.lengua)); return (await motor()).definirConLema(m); },
    async verbosInicio() { await traer(necesita.verbos()); return (await motor()).verbosInicio(); },
    async verbosBuscar(m) { await traer(necesita.verbos()); return (await motor()).verbosBuscar(m); },
    async verbosSesion(m) { await traer(necesita.verbos()); return (await motor()).verbosSesion(m); },
    /** Si el diccionario de esa lengua ya está leído (la primera búsqueda tarda unos segundos) */
    listo: (l) => necesita.dicc(l).every((r) => FSV.f.has(`${RAIZ}/${r}`)),
  };
  /** Al cambiar de perfil: el motor se crea de nuevo (sus cachés del paquete siguen en FSV) */
  const olvidarMotor = () => { MOTOR = null; FSV.dinamicos.clear(); FSV.dirs.clear(); };

  /** Un fichero JSON del paquete en la lengua del panel: la copia de <l>/lengua/<rel> si la interfaz no está en castellano y existe */
  async function leerPaquete(l, rel) {
    if (enL()) {
      const t = await window.Datos.texto(`idiomas/${l}/lengua/${rel}`, { opcional: true });
      if (t != null) { try { return JSON.parse(t); } catch { /* sigue con el original */ } }
    }
    return window.Datos.json(`idiomas/${l}/${rel}`);
  }
  const modo = () => (enL() ? 'l' : 'es');
  /** Materias de una lengua con sus títulos y los datos de su ficha (como paquete() de idiomasPanel.js) */
  function paquete(l) {
    const clave = `${l}|${modo()}`;
    if (!paquetes.has(clave)) {
      const m = modo();
      paquetes.set(clave, (async () => {
        const [mat, tit, lista] = await Promise.all([leerPaquete(l, 'materias.json'), leerPaquete(l, 'titulos.json'), window.Datos.lista(`idiomas/${l}/fichas`)]);
        if (!mat) return null;
        const tl = (tit && tit.titulos) || {};
        const materias = (mat.materias || []).map((x) => ({ ...x, ...(tl[x.id] || {}) }));
        const conFicha = new Set(), titulos = {};
        await enParalelo(lista.filter((e) => !e.carpeta && e.nombre.endsWith('.json')), 8, async (e) => {
          const d = await leerPaquete(l, `fichas/${e.nombre}`);
          if (!d || !d.id) return;
          conFicha.add(d.id);
          fichas.set(`${l}|${m}|${d.id}`, d);
          const tipos = {}; for (const x of d.ejercicios || []) tipos[x.tipo] = (tipos[x.tipo] || 0) + 1;
          titulos[d.id] = { titulo_es: d.titulo_es, descripcion_es: d.descripcion_es, descripcion_larga_es: d.descripcion_larga_es, n: (d.ejercicios || []).length, tipos };
        });
        return { materias, conFicha, titulos };
      })().catch(() => null));
    }
    return paquetes.get(clave);
  }
  /** Materias para pintar: con su ficha, su estado y sus datos */
  async function materiasDe(l) {
    const k = await paquete(l);
    if (!k) return null;
    const r = regs();
    return k.materias.map((m) => ({ ...m, ...(k.titulos[m.id] || {}), ficha: k.conFicha.has(m.id), estado: M.I.estadoMateria(r[m.id]) }));
  }
  async function ficha(l, id) {
    const clave = `${l}|${modo()}|${id}`;
    if (!fichas.has(clave)) {
      const d = await leerPaquete(l, `fichas/${id.split('.').slice(2).join('.')}.json`);
      if (d) fichas.set(clave, d);
    }
    return fichas.get(clave) || null;
  }
  /** Resumen de un registro para las tarjetas (como datos() de idiomasPanel.js) */
  const resumenRegistro = (r) => (r ? { sesiones: r.sesiones, notas: r.notas || [], ultima: r.ultima, due: r.tarjeta && r.tarjeta.due,
    vistos: Object.keys(r.ejercicios || {}).length } : null);

  // ---------------------------------------------------------------- pintar: marco común
  async function mostrar(destino, params) {
    principal = destino;
    conectar();
    if (!B) {
      principal.innerHTML = `<section class="idi"><header class="cabecera"><h1>Idiomas</h1></header><p class="cargando">${esc(ui('Leyendo tus idiomas…'))}</p></section>`;
      const r = await asegurarBase();
      if (r.error) {
        const msg = r.error === 'perfil' ? (r.hayPaquete ? 'Aún no tienes perfil de idiomas: créalo en VS Code (Panel Oposición › Idiomas). La app lo leerá de tu carpeta TCEE.'
          : 'Falta el paquete de idiomas (TCEE/idiomas). Se descarga con «Sincronizar» en VS Code.') : null;
        // sin perfil (y con el paquete): también se puede crear uno de prueba, en Ajustes › Idiomas
        const crear = r.error === 'perfil' && r.hayPaquete
          ? `<p class="idi-acciones"><button type="button" class="primario" data-a="perfilNuevo">${esc(ui('Crear un perfil de prueba'))}</button></p>` : '';
        principal.innerHTML = `<section class="idi"><header class="cabecera"><h1>Idiomas</h1></header><p class="aviso">${esc(msg ? ui(msg) : `No he podido leer tus idiomas: ${r.mensaje}`)}</p>${crear}</section>`;
        return;
      }
      if (!B.hayPaquete) {
        principal.innerHTML = `<section class="idi"><header class="cabecera"><h1>Idiomas</h1></header><p class="aviso">${esc(ui('Falta el paquete de idiomas (TCEE/idiomas). Se descarga con «Sincronizar» en VS Code.'))}</p></section>`;
        return;
      }
    }
    if (valida(params.get('l')) && lenguas().includes(params.get('l'))) st.lengua = params.get('l');
    if (params.get('vista') === 'ajustes') {   // los ajustes están ahora en la ventana de Ajustes (ajustes.js)
      params = new URLSearchParams();
      history.replaceState(null, '', dir());
      setTimeout(() => window.Ajustes.abrir('idiomas'), 0);
    }
    const v = params.get('vista'), fid = params.get('ficha'), cid = params.get('clase');
    pararVoz();
    partes();
    for (const x of EXT) if (x.salir) x.salir(v);
    const ext = v && EXT.find((x) => x.vistas && x.vistas[v]);
    if (ext) { vista = v; await ext.vistas[v](params); return; }
    if (fid) { vista = 'ficha'; await abrirFicha(fid); return; }
    if (cid) { vista = 'clase'; await abrirClase(cid); return; }
    if (v === 'clases') { vista = 'clases'; await pintarClases(); return; }
    if (v === 'biblioteca') { if (params.get('modo') === 'escucha' || params.get('modo') === 'lectura') st.modo = params.get('modo'); vista = 'biblioteca'; await pintarBiblioteca(); return; }
    if (v === 'sesion' && S) { vista = 'sesion'; pintarSesion(); return; }
    if (v === 'fin' && FIN) { vista = 'fin'; pintarFin(); return; }
    if (v === 'texto' && TX) { vista = 'texto'; pintarTexto(); return; }
    if (v) { history.replaceState(null, '', `#idiomas${lengua() !== 'en' ? `?l=${lengua()}` : ''}`); }
    vista = 'inicio';
    await pintarInicio();
  }
  /** Dirección de una vista (las de paso, sesión y texto, también; al recargar sin ella se vuelve al inicio) */
  const dir = (q = {}) => { const p = new URLSearchParams(); if (lengua() !== 'en') p.set('l', lengua()); for (const [k, v] of Object.entries(q)) if (v != null) p.set(k, v); const s = p.toString(); return `#idiomas${s ? `?${s}` : ''}`; };
  const ir = (q) => { const h = dir(q); if (location.hash === h) mostrar(principal, new URLSearchParams(h.split('?')[1] || '')); else location.hash = h; };

  function bandaPrueba() {
    // un perfil creado aquí: lo dice siempre (y se quita en Ajustes › Idiomas)
    const perfilPrueba = B && B.prueba ? `<p class="idi-prueba">${esc(ui('Perfil de prueba «{0}»: creado aquí, no se guarda.', (B.perfil || {}).nombre || ''))} <button type="button" class="idi-enlace" data-a="perfilAjustes">${esc(ui('Ajustes'))}</button></p>` : '';
    return perfilPrueba + (hayPrueba() ? `<p class="idi-prueba">${esc(ui('Cambios de prueba: no se guardan (esta versión de la app solo lee).'))} <button type="button" class="idi-enlace" data-a="deshacerPrueba">${esc(ui('Deshacer'))}</button></p>` : '');
  }
  function avisar(texto) {
    let z = principal && principal.querySelector('.idi-avisos');
    if (!z) return;
    z.innerHTML = `<p class="idi-aviso-flotante">${esc(texto)}</p>`;
    clearTimeout(z.reloj);
    z.reloj = setTimeout(() => { z.innerHTML = ''; }, 6000);
  }
  /** Lo que sigue en VS Code: un aviso al pulsarlo */
  const enVSCode = (nombre) => avisar(ui('{0} sigue en VS Code (Panel Oposición › Idiomas).', nombre));
  const marco = (clase, html) => `<section class="idi ${clase}">${html}<div class="idi-avisos" role="status"></div></section>`;
  const conservarScroll = (f) => { const y = principal.scrollTop; f(); principal.scrollTop = y; };
  /** El aviso de prueba al día en una vista ya pintada: se pone tras el primer cambio y se quita si ya no hay ninguno */
  function ponerBandaPrueba() {
    if (!principal) return;
    const b = principal.querySelector('.idi-prueba');
    if (!hayPrueba()) { if (b) b.remove(); return; }
    if (b) return;
    const ancla = principal.querySelector('.idi > .idi-barra, .idi > .idi-cab, .idi > .idi-p-cab');
    if (ancla) ancla.insertAdjacentHTML('afterend', bandaPrueba());
    else { const s = principal.querySelector('.idi'); if (s) s.insertAdjacentHTML('afterbegin', bandaPrueba()); }
  }

  /** Lo que las partes (idiomasPersonal.js, idiomasVerbos.js, idiomasExpresion.js) usan de aquí */
  function contexto() {
    return {
      esc, ui, enL, idiomaUI, lengua, lenguas, perfil, nomL, nivelDecl, NIVELES, L, loc, PR, hayPrueba, guardado, st, recordar,
      B: () => B, M: () => M, principal: () => principal, vista: () => vista, sesion: () => S, fichaAbierta: () => fichaAbierta,
      marco, bandaPrueba, ponerBandaPrueba, avisar, enVSCode, dir, ir, conservarScroll, refrescar, cambiarPerfil, aLaVista, cambiarModoUI,
      crearPerfilPrueba, eliminarPerfilPrueba, restaurarPerfil, esPerfilPrueba, nivelSimulado, trabajos: () => window.Trabajos || null,
      fechaCorta, fechaLarga, reloj, palabras, nPal, normal, btnEs, ocultaEs, sigEs,
      vozDisponible, decir, pararVoz, LECTOR, selectorVelocidad, parrafosHtml,
      cuerpoFicha, ficha, materiasDe, leerPaquete, jsonOpcional, enParalelo, regs, sesiones, textosHechos, anotaciones, miDicc, statsVerbos,
      leerBiblioteca, cartaTexto, textoParaPracticar, Motor, tituloDe,
      /** Textos propios de una parte, en las dos lenguas estudiadas (como APP_TR) */
      textos(t) { for (const lg of Object.keys(t)) APP_TR[lg] = Object.assign(APP_TR[lg] || {}, t[lg]); },
      /** Lo de otra parte (p. ej. Expresión usa el diccionario de Personal) */
      parte: (nombre) => (EXT || []).find((x) => x.nombre === nombre) || null,
    };
  }
  function partes() {
    if (EXT) return EXT;
    const A = contexto();
    EXT = [window.IdiomasPersonal, window.IdiomasVerbos, window.IdiomasExpresion].filter(Boolean).map((x) => x.crear(A));
    return EXT;
  }
  const parte = (nombre) => (EXT || []).find((x) => x.nombre === nombre) || null;

  // ---------------------------------------------------------------- inicio
  async function pintarInicio() {
    const l = lengua(), P = perfil();
    const ms = await materiasDe(l);
    if (vista !== 'inicio' || !principal || !B) return;
    if (!ms) { principal.innerHTML = marco('', `<p class="aviso">${esc(ui('Falta el paquete de idiomas (TCEE/idiomas). Se descarga con «Sincronizar» en VS Code.'))}</p>`); return; }
    const r = regs();
    const nivel = { gramatica: M.I.estimarNivel(ms, r, 'gramatica'), lexico: M.I.estimarNivel(ms, r, 'lexico') };
    const ahora = new Date();
    const pendientes = Object.entries(r).filter(([id, x]) => id.startsWith(`${l}.`) && x.tarjeta && new Date(x.tarjeta.due) <= ahora).length;
    const y = principal.scrollTop;
    principal.innerHTML = marco('idi-v-inicio', `
      <header class="idi-cab">
        <div class="idi-cab-tit"><h1>${esc(nomL(l))}</h1></div>
        <div class="segmentos idi-lenguas" role="group" aria-label="${esc(ui('IDIOMA:').replace(/:$/, ''))}">${lenguas().map((k) => `<button type="button" data-lengua="${k}" aria-pressed="${k === l}">${esc(nomL(k))}</button>`).join('')}</div>
        <div class="idi-perfil" title="${esc(ui('Perfil'))}"><span class="idi-avatar">${esc((P.nombre || '?').trim().charAt(0).toUpperCase())}</span>
          <span><b>${esc(P.nombre || '')}</b><small>${lenguas().map((k) => `${esc(nomL(k))} ${esc(nivelDecl(k))}`).join(' · ')}</small></span></div>
      </header>
      ${bandaPrueba()}
      ${compromisosHtml()}
      ${avisosNivel(l, nivelDecl(l), nivel)}
      <div class="idi-cuerpo">
        <aside class="idi-izq">
          <section class="idi-caja"><h3>${esc(ui('Empezar sesión'))}</h3><p class="idi-sub">${esc(ui('Destrezas y competencias'))}</p>
            <div class="idi-destrezas">${DESTREZAS.map((d) => botonSesion(d, pendientes)).join('')}</div>
            <div class="idi-especiales">${ESPECIALES.map((d) => botonSesion(d, pendientes)).join('')}</div></section>
          ${l === 'fr' ? `<a class="idi-barra-verbos" href="${dir({ vista: 'verbos' })}"><span class="idi-ico">🔁</span><span><b>${esc(ui('Practica los verbos'))}</b><small>${esc(ui('Entrenador de conjugación · 7.000 verbos · fichas de los grupos'))}</small></span></a>` : ''}
          ${cuadernoHtml(l, ms)}
          ${personalesHtml(l)}
          ${historialHtml(l)}
        </aside>
        <section class="idi-der">${fichasHtml(l, ms)}</section>
      </div>`);
    principal.scrollTop = y;
  }

  function botonSesion([k, icono, nombre0, desc0, vs], pendientes) {
    const n = k === 'repaso' ? pendientes : 0;
    const nombre = ui(nombre0), desc = k === 'repaso' && !n ? ui('Nada pendiente hoy') : ui(desc0);
    return `<button type="button" class="idi-sesion-btn${vs ? ' en-vs' : ''}${k === 'repaso' && n ? ' avisa' : ''}" ${vs ? `data-vs="${esc(nombre0)}"` : `data-sesion="${k}"`} ${k === 'repaso' && !n ? 'disabled' : ''} title="${esc(vs ? `${nombre}: ${ui('sigue en VS Code')}` : desc)}">
      <span class="idi-ico">${icono}</span><b>${esc(nombre)}${n ? ` <span class="idi-num">${n}</span>` : ''}</b><small>${esc(desc)}</small>${vs ? '<span class="idi-vs">VS Code</span>' : ''}</button>`;
  }

  function compromisosHtml() {
    const P = perfil();
    const cs = M.I.compromisos((P && P.compromisos) || [], sesiones());
    if (!cs.length) return '';
    const fecha = (iso) => { const [a, m, d] = iso.split('-').map(Number); return new Date(a, m - 1, d).toLocaleDateString(loc(), { day: 'numeric', month: 'short' }); };
    return `<div class="idi-reglas">${cs.map((c) => {
      const pct = c.regla.minutos ? Math.min(100, Math.round(100 * c.minutos / c.regla.minutos)) : (c.cumplido ? 100 : 0);
      const texto = M.I.textoRegla(c.regla, idiomaUI());
      return `<div class="idi-regla ${c.cumplido ? 'ok' : c.tocaHoy ? 'hoy' : ''}" title="${esc(texto)}"><b>${esc(texto)}</b>
        <span>${esc(c.regla.minutos ? ui('{0} de {1} min', c.minutos, c.regla.minutos) : ui('{0} sesión(es)', c.sesiones))} ${esc(c.regla.cada === 'dia' ? ui('hoy') : ui('del {0} al {1}', fecha(c.desde), fecha(c.hasta)))}${c.cumplido ? ' ✓' : c.tocaHoy ? ` · ${esc(ui('toca hoy'))}` : ''}</span>
        <i class="idi-carga"><i style="width:${pct}%"></i></i></div>`;
    }).join('')}</div>`;
  }

  function avisosNivel(l, decl, est) {
    const out = [];
    for (const [b, t0] of [['gramatica', 'gramática'], ['lexico', 'léxico']]) {
      const e = est[b]; if (!e) continue;
      const t = ui(t0);
      if (e.nivel && e.nivel !== decl) {
        const sube = NIVELES.indexOf(e.nivel) > NIVELES.indexOf(decl);
        out.push(`<div class="idi-aviso">💡 ${ui('Tus resultados en {0} ({1} materias trabajadas) encajan mejor con {2} que con {3}.', `<b>${esc(t)}</b>`, e.materias, `<b>${e.nivel}</b>`, decl)}
          ${esc(sube ? ui('Podrías subir el material.') : ui('Conviene reforzar la base.'))} <button type="button" class="idi-enlace" data-nivel-nuevo="${e.nivel}">${esc(ui('Cambiar mi nivel a {0}', e.nivel))}</button></div>`);
      }
      if (e.huecos && e.huecos.length) out.push(`<div class="idi-aviso suave">${esc(ui('En {0} hay {1} materia(s) de niveles inferiores que aún flojean: aparecerán antes en tus sesiones.', t, e.huecos.length))}</div>`);
    }
    return out.length ? `<div class="idi-avisos-nivel">${out.join('')}</div>` : '';
  }

  /** Cuaderno de errores compacto: barra de acumulación y repaso conjunto; el detalle, plegado (como el panel) */
  function cuadernoHtml(l, ms) {
    const errs = errores().filter((e) => !e.resuelto && e.lengua === l).slice(-300);
    const porMateria = {};
    for (const e of errs) (porMateria[e.materia] = porMateria[e.materia] || []).push(e);
    const titulo = (id) => { const m = ms.find((x) => x.id === id); return m ? tituloDe(m) : id; };
    const n = errs.length, carga = Math.min(100, Math.round((100 * n) / 40));
    const nivelCarga = n === 0 ? 'vacia' : n < 10 ? 'baja' : n < 25 ? 'media' : 'alta';
    const aviso = n === 0 ? ui('Sin errores pendientes.') : n < 10 ? ui('Pocos errores: repásalos cuando quieras.') : n < 25 ? ui('Se van acumulando: conviene un repaso.') : ui('Muchos errores acumulados: haz un repaso ya.');
    return `<section class="idi-caja"><h3>${esc(ui('Cuaderno de errores'))} <span class="idi-num ${n ? 'rojo' : 'gris'}">${n}</span></h3>
      <div class="idi-acum ${nivelCarga}" title="${esc(ui('{0} errores pendientes', n))}"><i style="width:${carga}%"></i></div>
      <p class="idi-mini tenue">${esc(aviso)}</p>
      ${n ? `<p class="idi-acciones"><button type="button" class="primario" data-errores="">⟳ ${esc(ui('Repasar los errores'))}</button></p>
      <details class="idi-cuaderno"><summary>${esc(ui('Ver el detalle por ficha'))}</summary>${Object.entries(porMateria).sort((a, b) => b[1].length - a[1].length).map(([id, es]) => `<details>
        <summary><span class="idi-cu-tit">${esc(titulo(id))}</span><span class="idi-num rojo">${es.length}</span><button type="button" class="idi-mini-btn" data-errores="${esc(id)}" title="${esc(ui('Repetir estos ejercicios'))}">${esc(ui('Practicar'))}</button></summary>
        <ul>${es.map((e) => `<li><div class="idi-cu-frase">${esc(e.frase || '')}</div><span class="idi-mal">${esc(e.respuesta || ui('(en blanco)'))}</span> → <span class="idi-bien">${esc(e.correcta)}</span>
          ${e.veces > 1 ? `<span class="tenue"> · ${esc(ui('{0} veces', e.veces))}</span>` : ''} <button type="button" class="idi-enlace" data-descartar="${esc(id)}|${esc(e.ejercicio)}" title="${esc(ui('Ya lo tengo claro: quitar del cuaderno'))}">${esc(ui('quitar'))}</button></li>`).join('')}</ul></details>`).join('')}</details>` : ''}</section>`;
  }

  function personalesHtml(l) {
    const d = miDicc().filter((x) => x.lengua === l);
    const notas = Object.entries(anotaciones()).filter(([id]) => id.startsWith(`${l}.`)).reduce((a, [, x]) => a + (x.marcas || []).length + (x.texto ? 1 : 0), 0);
    return `<section class="idi-caja idi-personales">
      <a class="idi-personal" href="${dir({ vista: 'diccionario' })}"><span class="idi-ico">📖</span><span><b>${esc(ui('Mi diccionario'))}</b><small>${esc(d.length === 1 ? ui('{0} entrada', d.length) : ui('{0} entradas', d.length))}</small></span></a>
      <a class="idi-personal" href="${dir({ vista: 'libreta' })}"><span class="idi-ico">📒</span><span><b>${esc(ui('Libreta'))}</b><small>${esc(notas === 1 ? ui('{0} subrayado o nota de tus fichas', notas) : ui('{0} subrayados y notas de tus fichas', notas))}</small></span></a>
    </section>`;
  }

  function historialHtml(l) {
    const ss = sesiones().filter((s) => s.lengua === l).slice(-6).reverse();
    if (!ss.length) return '';
    return `<section class="idi-caja"><h3>${esc(ui('Últimas sesiones'))}</h3><ul class="idi-hist">${ss.map((s) => {
      const pct = s.ejercicios ? Math.round((100 * s.aciertos) / s.ejercicios) : 0;
      return `<li${s.prueba ? ' class="prueba"' : ''}><span>${esc(fechaCorta(s.fecha))}</span><span>${esc(NOMBRE_SESION[s.tipo] ? ui(NOMBRE_SESION[s.tipo]) : s.tipo)}</span>
        <span class="idi-hist-barra" title="${esc(ui('{0} de {1}', s.aciertos, s.ejercicios))}"><i style="width:${pct}%"></i></span><span>${s.ejercicios ? `${pct} %` : '—'}</span><span class="tenue">${Math.round(s.minutos || 0)} min</span></li>`;
    }).join('')}</ul></section>`;
  }

  function fichasHtml(l, ms) {
    const t = L();
    const bloque = BLOQUES.includes(st.bloque) || st.bloque === 'todas' ? st.bloque : 'gramatica';
    const nv = nivelVista(l), decl = nivelDecl(l);
    const enBloque = ms.filter((m) => bloque === 'todas' || m.bloque === bloque);
    const xs = enBloque.filter((m) => m.nivel === nv);
    const conFicha = xs.filter((m) => m.ficha);
    const dom = conFicha.filter((m) => m.estado === 'dominada').length;
    const r = regs();
    return `<div class="idi-der-cab">
        <div class="segmentos idi-bloques" role="group" aria-label="${esc(ui('Mapa de materias'))}">${[...BLOQUES, 'todas'].map((b) => `<button type="button" data-bloque="${b}" aria-pressed="${b === bloque}">${esc(t[b])}</button>`).join('')}</div>
        <span class="idi-der-botones"><button type="button" class="idi-boton" data-ir-vista="biblioteca" title="${esc(ui('Textos para leer o escuchar y resumir'))}">📚 ${esc(ui('Biblioteca'))}</button>
          <button type="button" class="idi-boton" data-ir-vista="clases" title="${esc(ui('Tus clases con profesores: audio, ficheros y transcripción'))}">👩‍🏫 ${esc(ui('Clases'))}</button></span>
      </div>
      <div class="idi-niveles" role="tablist" aria-label="${esc(ui('Nivel'))}">${NIVELES.map((n) => {
        const ys = enBloque.filter((m) => m.nivel === n && m.ficha), d = ys.filter((m) => m.estado === 'dominada').length;
        return `<button type="button" role="tab" aria-selected="${n === nv}" class="idi-nivel n-${n}${n === decl ? ' tuyo' : ''}" data-nivel="${n}"
          title="${esc(`${n}${n === decl ? ` ${ui('(tu nivel)')}` : ''}: ${t.fichas(ys.length)}, ${t.dominadas(d)}`)}"><b>${n}</b>${n === decl ? '<sup>●</sup>' : ''}<i><i style="width:${ys.length ? (100 * d) / ys.length : 0}%"></i></i></button>`;
      }).join('')}</div>
      <p class="idi-der-res"><span>${esc(ui(DESC_NIVEL[nv]))}</span><span>${esc(t.fichas(conFicha.length))} · ${esc(t.dominadas(dom))}</span></p>
      ${xs.length ? `<div class="idi-cartas">${xs.map((m) => carta(m, t, resumenRegistro(r[m.id]))).join('')}</div>` : `<p class="vacio">${esc(t.vacio)}</p>`}`;
  }

  const anillo = (p, etiqueta, clase = '') => `<span class="idi-rosco"><span class="idi-anillo ${clase}" style="--p:${p}"><b>${p}</b></span><small>${esc(etiqueta)}</small></span>`;
  function carta(m, t, r) {
    const tieneNota = anotaciones()[m.id];
    if (!m.ficha) {
      return `<article class="idi-carta prep n-${m.nivel}"><div class="idi-carta-fila"><span class="idi-chip-niv">${m.nivel}</span><span class="idi-chip-bloque">${esc(t[m.bloque] || m.bloque)}</span></div>
        <h4>${esc(tituloDe(m))}</h4><p class="idi-carta-desc">${esc(descDe(m))}</p><div class="idi-carta-pie"><span class="tenue">⏳ ${esc(t.prep)}</span></div></article>`;
    }
    const media = r && r.notas.length ? r.notas.slice(-3).reduce((a, b) => a + b, 0) / Math.min(3, r.notas.length) : null;
    const av = r ? Math.round(100 * Math.min(1, (r.vistos || 0) / (m.n || 1))) : 0;
    return `<a class="idi-carta est-${m.estado} n-${m.nivel}" href="${dir({ ficha: m.id })}" data-materia="${esc(m.id)}" title="${esc(enL() ? (m.titulo_es || '') : (m.titulo_l || ''))}">
      <span class="idi-carta-fila"><span class="idi-chip-niv">${m.nivel}</span><span class="idi-chip-bloque">${esc(t[m.bloque] || m.bloque)}</span>
        ${m.oficial ? `<span class="idi-chip-of" title="${esc(`${t.oficial}: ${m.oficial}`)}">📘</span>` : ''}${tieneNota ? `<span title="${esc(t.conNota)}">📝</span>` : ''}
        <span class="idi-chip-est">${esc(t[m.estado] || t.nueva)}</span></span>
      <h4>${esc(tituloDe(m))}</h4>
      <span class="idi-carta-desc">${esc(descDe(m))}</span>
      <span class="idi-carta-pie">${r && r.sesiones
        ? `<span class="idi-roscos">${anillo(av, t.avance, 'av')}${anillo(Math.round((media || 0) * 100), t.dominio)}</span>
           <span class="idi-carta-datos"><span>${esc(t.hechos(r.vistos || 0, m.n || 0))}</span><span>${esc(t.sesiones(r.sesiones))}</span>${r.due ? `<span>${esc(t.repaso)}: ${esc(fechaCorta(r.due, t.loc))}</span>` : ''}</span>`
        : `<span class="idi-carta-datos"><span>${esc(t.sinEmpezar)}</span><span>${m.n || 0} ${esc(t.ejercicios)}</span></span>`}</span>
    </a>`;
  }

  // ---------------------------------------------------------------- ficha
  async function abrirFicha(id) {
    const l = id.split('.')[0];
    if (valida(l) && lenguas().includes(l)) st.lengua = l;
    principal.innerHTML = marco('idi-v-ficha', `<p class="cargando">${esc(ui('Cargando la ficha…'))}</p>`);
    const [f, ms] = await Promise.all([ficha(lengua(), id), materiasDe(lengua())]);
    if (vista !== 'ficha') return;
    if (!f) { principal.innerHTML = marco('idi-v-ficha', `<p class="aviso">${esc(ui('Falta la ficha {0}.', id))}</p><p><a href="${dir()}">← ${esc(ui('Volver a las fichas'))}</a></p>`); return; }
    const m = (ms || []).find((x) => x.id === id) || {};
    fichaAbierta = { l: lengua(), f, m: { ...m, relacionadas: relacionadas(ms, m) } };
    pintarFicha();
  }
  /** Subrayados y notas sobre un cuerpo de ficha recién pintado (idiomasPersonal.js) */
  function marcarFicha(cont, fid) {
    const p = parte('personal');
    if (p && cont) p.habilitarMarcas(cont, fid);
  }
  function pintarFicha() {
    const { l, f, m } = fichaAbierta;
    const r = resumenRegistro(regs()[f.id]);
    const t = L();
    principal.innerHTML = marco('idi-v-ficha', `
      <div class="idi-barra"><a href="${dir()}" class="idi-volver">← ${esc(ui('Volver a las fichas'))}</a><button type="button" class="primario" data-practicar="${esc(f.id)}">▶ ${esc(ui('Practicar esta ficha'))}</button></div>
      ${bandaPrueba()}
      <header class="idi-ficha-cab n-${f.nivel}">
        <p class="idi-carta-fila"><span class="idi-chip-niv">${esc(f.nivel)}</span><span class="idi-chip-bloque">${esc(t[m.bloque] || '')}</span><span class="idi-chip-est">${esc(t[m.estado] || t.nueva)}</span></p>
        <h2>${esc(m.titulo_l && enL() ? m.titulo_l : f.titulo)}</h2>
        ${enL() ? '' : `<p class="idi-ficha-sub">${esc(f.titulo_es || m.titulo_es || '')}</p>`}
        <p class="idi-ficha-stats">${r && r.sesiones ? `<span>${ui('{0} sesiones', `<b>${r.sesiones}</b>`)}</span><span>${ui('última nota {0}', `<b>${Math.round(100 * r.notas[r.notas.length - 1])} %</b>`)}</span>
          ${r.due ? `<span>${ui('próximo repaso {0}', `<b>${esc(fechaCorta(r.due))}</b>`)}</span>` : ''}` : `<span>${esc(ui('Aún sin practicar'))}</span>`}
          <span>${ui('{0} ejercicios', `<b>${(f.ejercicios || []).length}</b>`)}</span></p>
      </header>
      <div class="idi-ficha-cuerpo" lang="${l}">${cuerpoFicha(f, l, m, { marcable: true })}</div>
      <p class="idi-acciones centro"><button type="button" class="primario" data-practicar="${esc(f.id)}">▶ ${esc(ui('Practicar esta ficha'))}</button></p>`);
    marcarFicha(principal.querySelector('.idi-ficha-cuerpo'), f.id);
    principal.scrollTop = 0;
  }

  /**
   * Cuerpo de la ficha: las mismas secciones, en el mismo orden, para todas (como cuerpoFicha del panel). Los bloques llevan data-k
   * para anclar subrayados y notas (idiomasPersonal.js); con marcable, también la pista, la nota general y «＋ nota» en cada sección.
   */
  function cuerpoFicha(f, l, m, { compacta, marcable } = {}) {
    const sec = (clase, k, icono, titulo, html, abierta = true) => (html ? `<details class="idi-sec ${clase}" ${abierta ? 'open' : ''}>
      <summary><span class="idi-sec-ico">${icono}</span>${titulo}${marcable ? `<button type="button" class="idi-sec-nota" data-nota-sec="${k}" title="${esc(ui('Añadir un recuadro de nota al final de esta sección'))}">＋ ${esc(ui('nota'))}</button>` : ''}</summary>
      <div class="idi-sec-cuerpo" data-k="${k}">${html}</div></details>` : '');
    const cx = f.contexto || {};
    const resaltar = (s) => { const x = esc(s); const i = x.indexOf(':'); return i > 0 && i < 70 ? `<b>${x.slice(0, i)}</b>${x.slice(i)}` : x; };
    const que = `<p class="idi-desc" data-k="desc">${esc(f.descripcion_larga_es || f.descripcion_es || (m && m.descripcion_es) || '')}</p>
      ${cx.que_es || cx.por_que_importa || cx.cuando_se_usa ? `<div class="idi-ctx-rejilla">${[['que_es', '🔎', 'Qué es'], ['por_que_importa', '⭐', 'Por qué importa'], ['cuando_se_usa', '🕒', 'Cuándo se usa']]
        .filter(([c]) => cx[c]).map(([c, i, t]) => `<div class="idi-ctx"><h5>${i} ${esc(ui(t))}</h5><p data-k="ctx-${c}">${esc(cx[c])}</p></div>`).join('')}</div>` : ''}
      ${f.resumen ? `<p class="idi-resumen" data-k="resumen">${esc(f.resumen)}</p>` : ''}`;
    const reglas = (f.explicacion || []).map((b, i) => (b.tipo === 'texto' ? `<div class="idi-clave" data-k="r${i}">${esc(b.texto)}</div>`
      : b.tipo === 'lista' ? `<ul class="idi-lista" data-k="r${i}">${(b.items || []).map((x) => `<li>${resaltar(x)}</li>`).join('')}</ul>`
        : `<div class="idi-tabla-env" data-k="r${i}"><table class="idi-tabla"><thead><tr>${(b.cabecera || []).map((c) => `<th>${esc(c)}</th>`).join('')}</tr></thead><tbody>${(b.filas || []).map((rw) => `<tr>${rw.map((c) => `<td>${esc(c)}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`)).join('');
    const voz = vozDisponible();
    const ejemplos = (f.ejemplos || []).length ? `<div class="idi-ejemplos">${f.ejemplos.map((e, i) => `<div class="idi-ejemplo" data-k="ej${i}">
        <div class="idi-ej-frase">${voz ? `<button type="button" class="idi-voz" data-decir="${esc(e.frase)}" title="${esc(ui('Escuchar'))}" aria-label="${esc(ui('Escuchar'))}">🔊</button>` : ''}<b lang="${l}">${esc(e.frase)}</b>${e.traduccion && enL() ? btnEs() : ''}</div>
        ${e.traduccion ? (enL() ? ocultaEs(e.traduccion, 'div', 'idi-ej-trad') : `<div class="idi-ej-trad">${esc(e.traduccion)}</div>`) : ''}</div>`).join('')}</div>` : '';
    const errs = (f.errores_hispanohablantes || []).length ? `<div class="idi-errores">${f.errores_hispanohablantes.map((e, i) => `<div class="idi-error" data-k="err${i}">
        <div class="idi-err-mal">✗ ${esc(e.mal)}</div><div class="idi-err-bien">✓ ${esc(e.bien)}</div>${e.nota ? `<div class="idi-err-nota">${esc(e.nota)}</div>` : ''}</div>`).join('')}</div>` : '';
    const fu = f.fuente || {};
    const rel = (m && m.relacionadas) || [];
    const material = `${fu.nombre && fu.nombre !== 'propia'
      ? `<p>📚 ${esc(ui('Fuente:'))} <b>${esc(fu.nombre)}</b>${fu.autores ? `, ${esc(fu.autores)}` : ''}${fu.licencia ? ` (${esc(fu.licencia)})` : ''}${fu.url ? ` · <a href="${esc(fu.url)}" target="_blank" rel="noopener">${esc(ui('ver la página original'))}</a>` : ''}</p>`
      : `<p class="tenue">${esc(ui('Ficha propia del panel (CC BY-SA 4.0).'))}</p>`}
      ${m && m.oficial ? `<p>📘 <b>${l === 'fr' ? 'Inventaire linguistique des contenus clés des niveaux du CECRL' : 'Core Inventory for General English'}</b>
        (${l === 'fr' ? 'Eaquals–CIEP' : 'British Council–EAQUALS'}): <i>${esc(m.oficial)}</i>${m.nivel_oficial ? ` · ${esc(ui('nivel {0}', m.nivel_oficial))}` : ''}</p>` : ''}
      ${rel.length ? `<p class="idi-rel-tit">${esc(ui('Fichas relacionadas'))}</p><div class="idi-rel">${rel.map((r) => `<a class="idi-rel-chip n-${r.nivel}" href="${dir({ ficha: r.id })}"><span class="idi-chip-niv">${r.nivel}</span>${esc(tituloDe(r))}</a>`).join('')}</div>` : ''}
      <p class="idi-rel-tit">${esc(ui('Conjugar y escuchar'))}</p><p class="idi-mini">${l === 'fr'
        ? `<a href="https://leconjugueur.lefigaro.fr/" target="_blank" rel="noopener">Le Conjugueur</a> · <a href="https://tatoeba.org/fra/sentences/search?from=fra&amp;to=spa" target="_blank" rel="noopener">${esc(ui('Frases de Tatoeba'))}</a> · <a href="https://forvo.com/languages/fr/" target="_blank" rel="noopener">${esc(ui('Pronunciación (Forvo)'))}</a>`
        : `<a href="https://dictionary.cambridge.org/" target="_blank" rel="noopener">Cambridge Dictionary</a> · <a href="https://tatoeba.org/eng/sentences/search?from=eng&amp;to=spa" target="_blank" rel="noopener">${esc(ui('Frases de Tatoeba'))}</a> · <a href="https://youglish.com/english" target="_blank" rel="noopener">YouGlish</a>`}</p>`;
    return `${marcable ? `<p class="idi-pista-marcas">✎ ${ui('Selecciona cualquier texto de la ficha para {0} o {1}; con «＋ nota» añades un recuadro al final de una sección.', `<b>${esc(ui('subrayarlo'))}</b>`, `<b>${esc(ui('anotarlo'))}</b>`)}</p>
      <div class="idi-nota-general" data-k="general"></div>` : ''}
      ${sec('s-que', 'sec-que', '🎯', esc(ui('De qué trata')), que)}
      ${sec('s-reglas', 'sec-reglas', '📐', esc(ui('Reglas y claves')), reglas)}
      ${sec('s-ejemplos', 'sec-ejemplos', '💬', `${esc(ui('Ejemplos'))} <span class="tenue">(${(f.ejemplos || []).length})</span>`, ejemplos)}
      ${sec('s-errores', 'sec-errores', '⚠️', `${esc(ui('Errores típicos de hispanohablantes'))} <span class="tenue">(${(f.errores_hispanohablantes || []).length})</span>`, errs)}
      ${sec('s-material', 'sec-material', '📎', esc(ui('Material complementario')), material, !compacta)}`;
  }
  /** Fichas relacionadas: del mismo bloque, a un nivel de distancia como mucho, con más palabras del título en común (como el panel) */
  function relacionadas(ms, m) {
    if (!m || !m.id || !ms) return [];
    const nv = NIVELES.indexOf(m.nivel);
    const pal = (s) => new Set(String(s || '').toLowerCase().split(/[^a-záéíóúñü]+/).filter((w) => w.length > 4));
    const p0 = pal(`${m.titulo_es || m.titulo} ${m.descripcion}`);
    return ms.filter((x) => x.id !== m.id && x.ficha && x.bloque === m.bloque && Math.abs(NIVELES.indexOf(x.nivel) - nv) <= 1)
      .map((x) => { let c = 0; for (const w of pal(`${x.titulo_es || x.titulo} ${x.descripcion}`)) if (p0.has(w)) c += 1; return { x, c }; })
      .sort((a, b) => b.c - a.c || NIVELES.indexOf(a.x.nivel) - NIVELES.indexOf(b.x.nivel)).slice(0, 5).map((y) => y.x);
  }

  // ---------------------------------------------------------------- práctica (como empezar/responder/terminar de idiomasPanel.js, en memoria)
  async function empezar(tipo, materia) {
    const l = lengua(), P = perfil();
    const k = await paquete(l);
    if (!k) { avisar(ui('Falta el paquete de idiomas: ejecuta «Sincronizar».')); return; }
    const r = regs(), errs = errores();
    const n = (P.ajustes && P.ajustes.ejercicios) || 10;
    const nivel = nivelDecl(l);
    const nivelDe = Object.fromEntries(k.materias.map((m) => [m.id, m.nivel]));
    const semilla = Date.now();
    const rec = (bloque) => M.I.recomendar(k.materias, r, { bloque, nivel, conFicha: k.conFicha, semilla });
    let partes = [];
    if (tipo === 'errores' && !materia) {
      const porFicha = {};
      for (const e of errs) if (!e.resuelto && e.lengua === l && k.conFicha.has(e.materia)) (porFicha[e.materia] = porFicha[e.materia] || new Set()).add(e.ejercicio);
      let quedan = Math.max(n, 12);
      partes = Object.entries(porFicha).sort((a, b) => b[1].size - a[1].size).map(([id, xs]) => { const c = Math.min(xs.size, quedan); quedan -= c; return { id, n: c, solo: xs }; }).filter((x) => x.n > 0);
      if (!partes.length) { avisar(ui('Sin errores pendientes en este idioma.')); return; }
    } else if (tipo === 'ficha' || tipo === 'errores') partes = [{ id: materia, n }];
    else if (tipo === 'gramatica' || tipo === 'lexico') { const m = rec(tipo)[0]; if (m) partes = [{ id: m.id, n }]; }
    else if (tipo === 'repaso') {
      const vencidas = Object.entries(r).filter(([id, x]) => id.startsWith(`${l}.`) && x.tarjeta && new Date(x.tarjeta.due) <= new Date() && k.conFicha.has(id))
        .sort((a, b) => a[1].tarjeta.due.localeCompare(b[1].tarjeta.due)).slice(0, 3).map(([id]) => id);
      if (!vencidas.length) { avisar(ui('No tienes fichas pendientes de repaso en este idioma.')); return; }
      partes = vencidas.map((id) => ({ id, n: Math.max(4, Math.round(n / vencidas.length)) }));
    } else if (tipo === 'azar') {
      const elegidas = M.I.barajar([...rec('gramatica').slice(0, 4), ...rec('lexico').slice(0, 4)], semilla).slice(0, 2);
      partes = elegidas.map((m) => ({ id: m.id, n: Math.max(4, Math.round(n / 2)) }));
    }
    if (!partes.length) { avisar(ui('No hay fichas disponibles para esta sesión todavía.')); return; }
    const bloques = [];
    for (const { id, n: cuantos, solo } of partes) {
      const fi = await ficha(l, id);
      if (!fi) { avisar(ui('Falta la ficha {0}.', id)); return; }
      const ajuste = M.I.nivelNum(nivel) - M.I.nivelNum(fi.nivel || nivelDe[id] || nivel);
      let ejs = M.I.elegirEjercicios(fi, r[id], cuantos, semilla, ajuste);
      if (solo) ejs = M.I.barajar(fi.ejercicios.filter((e) => solo.has(e.id)), semilla).slice(0, cuantos);
      else if (tipo === 'errores') {
        const fallados = new Set(errs.filter((e) => e.materia === id && !e.resuelto).map((e) => e.ejercicio));
        ejs = [...fi.ejercicios.filter((e) => fallados.has(e.id)), ...ejs.filter((e) => !fallados.has(e.id))].slice(0, cuantos);
      }
      bloques.push({ ficha: fi, ejercicios: ejs });
    }
    S = { id: `s${semilla}`, lengua: l, tipo, inicio: new Date().toISOString(), bloques, i: 0, resultados: [], t0: Date.now(), respuesta: '' };
    S.items = bloques.flatMap((b, kk) => b.ejercicios.map((e) => ({ ...e, materia: b.ficha.id, k: kk })));
    S.fichaPintada = null;
    FIN = null;
    ir({ vista: 'sesion' });
  }

  let tic = null;
  function pintarSesion() {
    if (!S) { ir({}); return; }
    const it = S.items[S.i], b = S.bloques[it.k], l = S.lengua;
    const hecho = S.resultados.find((x) => x.indice === S.i);
    const plegada = !!st.plegada;
    if (!principal.querySelector('.idi-practica') || S.fichaPintada !== `${b.ficha.id}|${plegada}`) {
      principal.innerHTML = marco('idi-v-sesion', `${bandaPrueba()}<div class="idi-practica${plegada ? ' plegada' : ''}">
        <aside class="idi-pr-ficha">
          <div class="idi-pr-ficha-cab"><button type="button" class="idi-plegar" data-a="plegar" title="${esc(plegada ? ui('Desplegar la ficha') : ui('Plegar la ficha'))}" aria-label="${esc(plegada ? ui('Desplegar la ficha') : ui('Plegar la ficha'))}">${plegada ? '▶' : '◀'}</button>
            ${plegada ? `<span class="idi-vertical">${esc(ui('Ficha'))}</span>` : `<span class="idi-chip-niv n-${b.ficha.nivel}">${esc(b.ficha.nivel)}</span><b>${esc(b.ficha.titulo)}</b>`}</div>
          ${plegada ? '' : `<div class="idi-pr-ficha-cuerpo" lang="${l}">${cuerpoFicha(b.ficha, l, null, { compacta: true, marcable: true })}</div>`}
        </aside>
        <section class="idi-pr-ej"></section></div>`);
      S.fichaPintada = `${b.ficha.id}|${plegada}`;
      if (!plegada) marcarFicha(principal.querySelector('.idi-pr-ficha-cuerpo'), b.ficha.id);
    }
    const zona = principal.querySelector('.idi-pr-ej');
    zona.innerHTML = `<div class="idi-pr-cab">
        <span class="idi-pr-tipo">${esc(ui(NOMBRE_SESION[S.tipo] || 'Sesión'))}${S.bloques.length > 1 ? ` · ${esc(ui('ficha {0} de {1}', it.k + 1, S.bloques.length))}` : ''}</span>
        <span class="tenue">⏱ <span class="idi-reloj">${reloj((Date.now() - S.t0) / 1000)}</span></span>
        <button type="button" class="idi-boton" data-a="terminar">${esc(ui('Terminar'))}</button></div>
      <div class="idi-pr-puntos">${S.items.map((x, j) => { const rr = S.resultados.find((y) => y.indice === j); return `<i class="${rr ? (rr.ok ? 'ok' : 'mal') : j === S.i ? 'actual' : ''}"></i>`; }).join('')}</div>
      <div class="idi-ej-tarjeta" data-ej="${esc(it.id)}" data-ej-materia="${esc(it.materia)}">
        <p class="idi-ej-num">${esc(ui('Ejercicio {0} de {1}', S.i + 1, S.items.length))} <span class="idi-ej-tipo">${esc(TIPO_EJ[it.tipo] ? ui(TIPO_EJ[it.tipo]) : it.tipo)}</span></p>
        <p class="idi-enun">${esc(it.enunciado || '')}</p>
        ${campoEjercicio(it, hecho, l)}
        <div class="idi-veredicto">${hecho ? veredicto(hecho, l) : ''}</div>
        <div class="idi-ej-botones">${hecho ? `<button type="button" class="primario" data-a="siguiente">${esc(S.i + 1 < S.items.length ? ui('Siguiente →') : ui('Ver resultado'))}</button>`
          : `<button type="button" class="primario" data-a="comprobar">${esc(ui('Comprobar'))}</button><button type="button" class="idi-boton" data-a="nose">${esc(ui('No lo sé'))}</button>`}</div>
      </div>
      <p class="tenue idi-mini centro">${esc(ui('Intro = comprobar / siguiente'))}</p>`;
    const inp = zona.querySelector('.idi-resp');
    if (inp && !hecho) inp.focus();
    const sig = zona.querySelector('[data-a="siguiente"]');
    if (sig) sig.focus({ preventScroll: true });
    clearInterval(tic);
    tic = setInterval(() => { const x = principal && principal.querySelector('.idi-reloj'); if (!x || !S) { clearInterval(tic); return; } x.textContent = reloj((Date.now() - S.t0) / 1000); }, 1000);
  }
  /** Siempre se escribe la respuesta: en «elige» las opciones y en «ordena» las palabras son solo pista (como el panel) */
  function campoEjercicio(it, hecho, l) {
    const frase = esc(it.frase || '').replace('___', '<span class="idi-hueco">____</span>');
    let pistas = '';
    if (it.tipo === 'eleccion') pistas = `<div class="idi-pistas"><small>${esc(ui('Opciones (escríbela):'))}</small>${(it.opciones || []).map((o) => `<span class="idi-pista ${hecho ? ((hecho.respuestas || []).includes(o) ? 'ok' : normal(hecho.respuesta) === normal(o) ? 'mal' : '') : ''}">${esc(o)}</span>`).join('')}</div>`;
    else if (it.tipo === 'ordenar') pistas = `<div class="idi-pistas"><small>${esc(ui('Palabras:'))}</small>${(it.palabras || []).map((w) => `<span class="idi-pista">${esc(w)}</span>`).join('')}</div>`;
    const pista = ui(it.tipo === 'hueco' || it.tipo === 'eleccion' ? 'Escribe lo que va en el hueco' : it.tipo === 'ordenar' ? 'Escribe la frase ordenada' : 'Escribe la frase completa');
    return `${it.tipo === 'ordenar' ? '' : `<p class="idi-frase" lang="${l}">${frase}</p>`}${pistas}<input class="idi-resp" type="text" lang="${l}" autocomplete="off" spellcheck="false" placeholder="${esc(pista)}"
      value="${esc(hecho ? hecho.respuesta : S.respuesta || '')}" ${hecho ? 'disabled' : ''}>`;
  }
  function comprobar(enBlanco) {
    if (!S) return;
    const it = S.items[S.i];
    if (S.resultados.some((x) => x.indice === S.i)) return;
    const inp = principal.querySelector('.idi-resp');
    const resp = enBlanco ? '' : (inp ? inp.value : '');
    if (!enBlanco && !String(resp).trim()) return;
    const fi = S.bloques[it.k].ficha;
    const ej = (fi.ejercicios || []).find((e) => e.id === it.id) || it;
    const r = M.I.corregir(ej, resp);
    const suya = r.ok ? ((ej.por_opcion || {})[Object.keys(ej.por_opcion || {}).find((o) => M.I.normalizar(o) === M.I.normalizar(resp))] || null) : M.I.explicarRespuesta(ej, resp);
    S.resultados.push({ indice: S.i, materia: it.materia, ejercicio: it.id, ok: r.ok, casi: r.casi, respuesta: resp, correcta: r.correcta,
      respuestas: ej.respuestas || [], explicacion: ej.explicacion || '', breve: ej.explicacion_breve || '', traduccion: ej.traduccion || '', suya, porOpcion: ej.por_opcion || null,
      glosario: ej.glosario || [], tipo: it.tipo, frase: it.frase || (it.palabras || []).join(' '), enunciado: it.enunciado });
    pintarSesion();
  }
  function marcarDiferencias(suya, buena) {
    const enBuena = new Set(normal(buena).split(' ').map((w) => w.replace(/[,;:]/g, '')));
    return String(suya).split(/(\s+)/).map((w) => (/^\s+$/.test(w) || !w || enBuena.has(normal(w).replace(/[,;:]/g, '')) ? esc(w) : `<span class="idi-dif">${esc(w)}</span>`)).join('');
  }
  /** Corrección ampliada, como el panel: tu respuesta frente a la buena, la frase con su traducción, por qué, la regla, las opciones y el vocabulario */
  function veredicto(h, l) {
    const buena = h.respuestas[0] || h.correcta || '';
    const completa = buena && /___/.test(h.frase || '') ? h.frase.replace('___', buena).replace(/\s*\([^)]*\)\s*([.!?…]?)\s*$/, '$1') : (['ordenar', 'transformar', 'corregir'].includes(h.tipo) ? buena : '');
    const otras = h.respuestas.filter((x) => normal(x) !== normal(h.ok ? h.respuesta : buena));
    const titulo = h.ok ? `✓ ${ui('Correcto')}` : h.casi ? `✗ ${ui('Casi: revisa los acentos o las mayúsculas')}` : h.respuesta ? `✗ ${ui('No es correcto')}` : ui('La respuesta era…');
    const porQue = h.suya ? `<div class="idi-ver-bloque"><h5>${h.ok ? `👍 ${esc(ui('Por qué tu respuesta es correcta'))}` : `🔍 ${ui('Por qué «{0}» no vale', esc(h.respuesta))}`}</h5><p>${esc(h.suya)}</p></div>`
      : !h.ok && h.respuesta ? `<div class="idi-ver-bloque"><h5>🔍 ${esc(ui('Qué cambia respecto a la solución'))}</h5>
        <p>${esc(h.casi ? ui('Las palabras son las correctas, pero falla algún acento o una mayúscula: en esta lengua el acento distingue palabras, así que cuenta como fallo.') : ui('Las partes en rojo de tu respuesta no aparecen en la solución; compáralas con ella y relee la regla de abajo.'))}</p></div>` : '';
    const opciones = h.porOpcion ? `<details class="idi-ver-bloque" ${h.ok ? '' : 'open'}><summary>🔁 ${esc(ui('Todas las opciones, una a una'))}</summary><ul class="idi-opciones-lista">${Object.entries(h.porOpcion).map(([o, t]) => `<li class="${h.respuestas.includes(o) ? 'ok' : 'mal'}">
        <b>${h.respuestas.includes(o) ? '✓' : '✗'} ${esc(o)}</b> — ${esc(t)}</li>`).join('')}</ul></details>` : '';
    const voz = vozDisponible();
    return `<div class="idi-ver ${h.ok ? 'ok' : 'mal'}">
      <div class="idi-ver-cab">${esc(titulo)}</div>
      <div class="idi-ver-par">
        ${h.respuesta ? `<div><small>${esc(ui('Tu respuesta'))}</small><span class="${h.ok ? 'idi-bien' : 'idi-tuya-mal'}" lang="${l}">${h.ok ? esc(h.respuesta) : marcarDiferencias(h.respuesta, buena)}</span></div>` : ''}
        ${h.ok ? '' : `<div><small>${esc(ui('Respuesta correcta'))}</small><b class="idi-bien" lang="${l}">${esc(buena)}</b></div>`}
        ${otras.length ? `<div><small>${esc(ui('También vale'))}</small>${otras.map((x) => `<b lang="${l}">${esc(x)}</b>`).join(' · ')}</div>` : ''}
      </div>
      ${completa ? `<div class="idi-ver-frase">${voz ? `<button type="button" class="idi-voz" data-decir="${esc(completa)}" title="${esc(ui('Escuchar la frase'))}" aria-label="${esc(ui('Escuchar la frase'))}">🔊</button>` : ''}<span><b lang="${l}">${esc(completa)}</b>${h.traduccion ? (enL() ? `${btnEs()}${ocultaEs(h.traduccion, 'div')}` : `<br><span class="tenue">${esc(h.traduccion)}</span>`) : ''}</span></div>` : ''}
      ${porQue}
      ${h.explicacion ? `<div class="idi-ver-bloque"><h5>📐 ${esc(ui('La regla, aplicada a esta frase'))}</h5><p>${esc(h.explicacion)}</p></div>` : ''}
      ${opciones}
      ${(h.glosario || []).length ? `<div class="idi-ver-bloque"><h5>📖 ${esc(ui('Vocabulario'))}</h5><div class="idi-glos">${h.glosario.map((g) => `<span><b lang="${l}">${esc(g.palabra)}</b> ${sigEs(g.definicion_l, g.significado)}</span>`).join('')}</div></div>` : ''}
    </div>`;
  }
  function siguiente() {
    if (!S) return;
    S.respuesta = '';
    if (S.i + 1 < S.items.length) { S.i += 1; pintarSesion(); principal.scrollTop = 0; } else terminar();
  }
  /** Fin de la sesión: lo mismo que guarda el panel (registro de cada ficha, repaso con ts-fsrs, cuaderno de errores, sesiones), en memoria */
  function terminar() {
    clearInterval(tic);
    if (!S) return;
    if (!S.resultados.length) { S = null; ir({}); return; }
    const r = regs();
    const errs = (PR.errores || B.errores).map((e) => ({ ...e }));
    const ahora = new Date().toISOString();
    const porMateria = {};
    for (const x of S.resultados) (porMateria[x.materia] = porMateria[x.materia] || []).push(x);
    const resumen = [];
    for (const [id, rs] of Object.entries(porMateria)) {
      const nota = rs.filter((x) => x.ok).length / rs.length;
      const prev = r[id];
      const reg = prev ? JSON.parse(JSON.stringify(prev)) : { intentos: 0, aciertos: 0, sesiones: 0, notas: [], ejercicios: {} };
      reg.intentos += rs.length; reg.aciertos += rs.filter((x) => x.ok).length; reg.sesiones += 1; reg.ultima = ahora;
      reg.notas = [...(reg.notas || []), Math.round(nota * 100) / 100].slice(-10);
      reg.tarjeta = M.I.repasar(reg.tarjeta, nota);
      reg.ejercicios = reg.ejercicios || {};
      for (const x of rs) {
        const e = reg.ejercicios[x.ejercicio] || { fallos: 0 };
        e.ultima = ahora;
        if (x.ok) { if (e.fallos) e.corregido = true; } else { e.fallos += 1; e.corregido = false; }
        reg.ejercicios[x.ejercicio] = e;
        const previo = errs.find((q) => q.materia === id && q.ejercicio === x.ejercicio && !q.resuelto);
        if (!x.ok) {
          if (previo) { previo.veces += 1; previo.respuesta = x.respuesta; previo.fecha = ahora; }
          else errs.push({ lengua: S.lengua, materia: id, ejercicio: x.ejercicio, frase: x.frase, enunciado: x.enunciado, respuesta: x.respuesta, correcta: x.correcta, fecha: ahora, veces: 1 });
        } else if (previo) previo.resuelto = ahora;
      }
      PR.regs[id] = reg;
      resumen.push({ materia: id, nota, proximo: reg.tarjeta.due });
    }
    PR.errores = errs;
    PR.sesiones.push({ id: S.id, fecha: S.inicio, lengua: S.lengua, tipo: S.tipo, minutos: Math.round((Date.now() - S.t0) / 6000) / 10,
      materias: resumen.map((x) => x.materia), ejercicios: S.resultados.length, aciertos: S.resultados.filter((x) => x.ok).length, prueba: true });
    FIN = { S, resumen, segundos: (Date.now() - S.t0) / 1000 };
    S = null;
    ir({ vista: 'fin' });
  }
  function pintarFin() {
    const r = FIN.S.resultados, ok = r.filter((x) => x.ok).length;
    const pct = r.length ? Math.round((100 * ok) / r.length) : 0;
    const titulos = Object.fromEntries(FIN.S.bloques.map((b) => [b.ficha.id, enL() ? (b.ficha.titulo || b.ficha.titulo_es) : (b.ficha.titulo_es || b.ficha.titulo)]));
    principal.innerHTML = marco('idi-v-fin', `${bandaPrueba()}
      <div class="idi-fin">
        <div class="idi-fin-cab">
          <span class="idi-anillo grande" style="--p:${pct}"><b>${pct}%</b></span>
          <h2>${esc(ui('{0} de {1}', ok, r.length))} · ${esc(pct >= 90 ? ui('¡Excelente!') : pct >= 70 ? ui('Bien') : pct >= 50 ? ui('Vas por buen camino') : ui('A repasar'))}</h2>
          <p class="tenue">${esc(ui('{0} de práctica', reloj(FIN.segundos)))} · ${esc(ui('Sesión terminada (de prueba): no se guarda.'))}</p>
          <div class="idi-fin-fichas">${FIN.resumen.map((x) => `<div><b>${esc(titulos[x.materia] || x.materia)}</b><span>${Math.round(100 * x.nota)} %</span>
            <span class="tenue">${esc(ui('próximo repaso: {0}', fechaLarga(x.proximo)))}</span></div>`).join('')}</div>
        </div>
        ${r.some((x) => !x.ok) ? `<section class="idi-caja"><h3>${esc(ui('Para revisar'))}</h3><div class="idi-errores">${r.filter((x) => !x.ok).map((x) => `<div class="idi-error">
          <div class="idi-cu-frase">${esc(x.frase)}</div><div class="idi-err-mal">✗ ${esc(x.respuesta || ui('(en blanco)'))}</div><div class="idi-err-bien">✓ ${esc(x.correcta)}</div>
          ${x.breve || x.explicacion ? `<div class="idi-err-nota">${esc(x.breve || x.explicacion)}</div>` : ''}</div>`).join('')}</div>
          <p class="tenue idi-mini">${esc(ui('Estos errores quedan en tu cuaderno y volverán a salir en los próximos repasos.'))}</p></section>` : ''}
        <p class="idi-acciones centro"><a class="idi-boton primario" href="${dir()}">${esc(ui('Volver al inicio'))}</a></p>
      </div>`);
    principal.scrollTop = 0;
  }

  // ---------------------------------------------------------------- clases con profesores (lista y cada clase; leer y escuchar)
  const claseDe = (c) => PR.clases.get(c.id) || c;
  /** Las clases que se ven: las de la carpeta (sin las eliminadas de prueba, con sus cambios de prueba) y las creadas aquí */
  function clasesVisibles() {
    const deCarpeta = (K.lista || []).filter((c) => !PR.clasesFuera.has(c.id)).map(claseDe);
    const ids = new Set(deCarpeta.map((c) => c.id));
    const nuevas = [...PR.clases.values()].filter((c) => c.nueva && !ids.has(c.id));
    return [...deCarpeta, ...nuevas].sort((a, b) => String(b.fecha).localeCompare(String(a.fecha)));
  }
  async function leerClases() {
    const ds = (await window.Datos.lista(`${B.dir}/clases`)).filter((e) => e.carpeta);
    const xs = [];
    await enParalelo(ds, 4, async (e) => { const c = await window.Datos.json(`${B.dir}/clases/${e.nombre}/clase.json`); if (c && c.id) xs.push(c); });
    return xs.sort((a, b) => String(b.fecha).localeCompare(String(a.fecha)));
  }
  async function pintarClases() {
    principal.innerHTML = marco('idi-v-clases', `<div class="idi-barra"><a href="${dir()}" class="idi-volver">← ${esc(ui('Inicio'))}</a><h2>👩‍🏫 ${esc(ui('Clases'))} · ${esc(nomL(lengua()))}</h2>
      <button type="button" class="idi-boton primario" data-a="claseNueva">+ ${esc(ui('Nueva clase'))}</button></div>
      ${bandaPrueba()}<p class="idi-ayuda">${esc(ui('Para tus clases con profesores (Meet, Teams…): apuntes, ficheros, el audio de la clase y su transcripción. Todo se guarda solo en este Mac, en tu carpeta de idiomas, con el audio comprimido (unos 14 MB por hora).'))}</p>
      <div class="idi-k-lista"><p class="cargando">${esc(ui('Cargando…'))}</p></div>`);
    K.lista = K.lista || await leerClases();
    if (vista !== 'clases') return;
    const xs = clasesVisibles().filter((c) => c.lengua === lengua());
    const z = principal.querySelector('.idi-k-lista');
    z.innerHTML = xs.length ? `<div class="idi-textos">${xs.map((c) => {
      const min = Math.round((c.audios || []).reduce((a, x) => a + (x.segundos || 0), 0) / 60);
      return `<a class="idi-ctexto" href="${dir({ clase: c.id })}">
        <span class="idi-carta-fila"><span class="idi-chip-bloque">${esc(fechaCorta(c.fecha))}</span>${c.profesor ? `<span class="tenue">${esc(c.profesor)}</span>` : ''}${c.guardada ? '<span title="🔒">🔒</span>' : ''}${c.nueva ? `<span class="idi-chip-prueba">${esc(ui('prueba'))}</span>` : ''}
          <span class="tenue idi-der-auto">${min ? `🎙 ${esc(ui('{0} min', min))}` : ''}${(c.transcripciones || []).length ? ' · 📝' : ''}${(c.adjuntos || []).length ? ` · 📎 ${c.adjuntos.length}` : ''}</span></span>
        <h4>${esc(c.titulo)}</h4>${c.notas ? `<span class="idi-carta-desc">${esc(String(c.notas).slice(0, 160))}</span>` : ''}</a>`;
    }).join('')}</div>` : `<p class="vacio">${esc(ui('Aún no hay clases de este idioma.'))}</p>`;
  }

  async function abrirClase(id) {
    principal.innerHTML = marco('idi-v-clase', `<p class="cargando">${esc(ui('Cargando…'))}</p>`);
    const c0 = PR.clases.get(id) || (PR.clasesFuera.has(id) ? null : await window.Datos.json(`${B.dir}/clases/${id}/clase.json`));
    if (vista !== 'clase') return;
    if (!c0) { principal.innerHTML = marco('idi-v-clase', `<p class="aviso">${esc(ui('Clase no encontrada.'))}</p>`); return; }
    if (c0.lengua && lenguas().includes(c0.lengua)) st.lengua = c0.lengua;
    if (!K.clase || K.clase.id !== c0.id) { K.verAudio = false; prepararAudioClase(c0); }
    K.clase = c0;
    pintarClase();
  }
  /** El audio de la clase: lo sirve la envoltura desde la carpeta TCEE (por trozos, desde la 0.3) */
  async function prepararAudioClase(c) {
    AUDK.pause();
    const a = (c.audios || [])[0];
    K.audio = a ? { fichero: a.fichero, segundos: a.segundos || 0, estado: 'cargando' } : null;
    if (!a) return;
    if (a.prueba) {   // de prueba: el subido se escucha desde la memoria; el «grabado» no tiene sonido
      K.audio.estado = a._url ? 'listo' : 'nuevo';
      if (a._url) { AUDK.src = a._url; AUDK.playbackRate = guardado().leer('idiomasVelocidad', 1) || 1; }
      repintarAudio();
      return;
    }
    const url = `/datos/${window.Datos.ruta(`${B.dir}/clases/${c.id}/${a.fichero}`)}`;
    let estado = 'falta';
    try {
      const r = await fetch(url, { headers: { Range: 'bytes=0-1' }, cache: 'no-store' });
      estado = r.ok ? 'listo' : 'falta';
    } catch { estado = 'falta'; }
    if (!K.audio || K.audio.fichero !== a.fichero || !K.clase || K.clase.id !== c.id) return;
    K.audio.estado = estado;
    if (estado === 'listo') { AUDK.src = url; AUDK.playbackRate = guardado().leer('idiomasVelocidad', 1) || 1; }
    repintarAudio();
  }

  function pintarClase() {
    const c = K.clase;
    const bloq = !!c.guardada;
    const prueba = PR.clases.has(c.id);
    const verAudio = !bloq || K.verAudio;
    principal.innerHTML = marco('idi-v-clase', `
      <div class="idi-barra"><a href="${dir({ vista: 'clases' })}" class="idi-volver">← ${esc(ui('Clases'))}</a>
        <h2>👩‍🏫 ${esc(c.titulo)}</h2><span class="tenue">${esc(fechaCorta(c.fecha))}${c.profesor ? ` · ${esc(c.profesor)}` : ''}</span>
        <span class="idi-der-auto idi-k-acciones">${bloq ? `<span class="idi-candado">🔒 ${esc(ui('Guardada'))}</span><button type="button" class="idi-boton" data-a="claseEditar">${esc(ui('Editar'))}</button>
          ${(c.audios || []).length ? `<button type="button" class="idi-boton" data-a="claseAudio">${esc(K.verAudio ? ui('Ocultar audio') : `🎧 ${ui('Recuperar audio')}`)}</button>` : ''}`
          : `<button type="button" class="idi-boton primario" data-a="claseGuardar">💾 ${esc(ui('Guardar'))}</button>`}
          <button type="button" class="idi-boton peligro" data-a="claseEliminar">${esc(ui('Eliminar'))}</button></span></div>
      ${bandaPrueba()}
      <div class="idi-k-dos">
        <div class="idi-k-izq">
          ${verAudio ? `<div class="idi-k-audio">${audioClaseHtml()}</div>` : ''}
          <section class="idi-caja idi-k-tx"><h3>📝 ${esc(ui('Transcripción'))}</h3>${transcripcionHtml(c)}</section>
        </div>
        <div class="idi-k-der">
          ${bloq ? '' : `<section class="idi-caja idi-k-gestion">${gestionAudioHtml(c)}</section>`}
          <section class="idi-caja"><h3>🗒 ${esc(ui(prueba || !bloq ? 'Notas (de prueba: no se guardan)' : 'Notas'))}</h3>
            <textarea class="idi-k-notas" rows="10" ${bloq ? 'readonly' : ''} placeholder="${esc(ui('Correcciones del profesor, vocabulario, deberes…'))}">${esc(c.notas || '')}</textarea></section>
          <section class="idi-caja"><h3>📎 ${esc(ui('Ficheros'))}</h3>
            ${(c.adjuntos || []).length ? `<ul class="idi-k-adj">${c.adjuntos.map((a) => `<li><button type="button" class="idi-enlace" data-adj="${esc(a.fichero)}">${esc(a.original || a.fichero)}</button>${a.prueba ? ` <span class="idi-chip-prueba">${esc(ui('prueba'))}</span>` : ''}
              <span class="tenue idi-mini">${esc(ui(a.tipo || 'texto'))} · ${a.bytes > 1e6 ? `${(a.bytes / 1e6).toFixed(1)} MB` : `${Math.max(1, Math.round((a.bytes || 0) / 1e3))} KB`}</span></li>`).join('')}</ul>`
              : `<p class="tenue idi-mini">${esc(ui('Textos, PDF, documentos de Word (se guardan como texto) o imágenes.'))}</p>`}
            ${bloq ? '' : `<p class="idi-acciones"><button type="button" class="idi-boton" data-a="claseAdjuntar">＋ ${esc(ui('Añadir ficheros'))}</button></p><input type="file" multiple hidden data-k-adjuntar>`}
            <div class="idi-k-ver"></div></section>
          <p class="tenue idi-mini">${esc(ui('Corregir la transcripción (doble clic en una palabra) sigue en VS Code.'))}</p>
        </div>
      </div>`);
    K.wActual = -1;
    actualizarAudio();
  }

  function audioClaseHtml() {
    const a = K.audio;
    if (!a) return `<p class="tenue idi-mini">${esc(ui('Cuando tengas el audio, pulsa «Transcribir». Se hace en el Mac y tarda más o menos un cuarto de lo que dure la clase.'))}</p>`;
    if (a.estado === 'falta') return `<p class="tenue">${esc(ui('El audio de esta clase no está en este Mac.'))}</p>`;
    if (a.estado === 'nuevo') return `<p class="tenue">${esc(ui('Grabación de prueba: no hay sonido (la app todavía no graba).'))}</p>`;
    const dur = a.segundos || AUDK.duration || 0;
    const pct = (t) => `${(Math.max(0, Math.min(dur, t)) / (dur || 1)) * 100}%`;
    const v = (K.clase.voces || {})[a.fichero];
    const vel = AUDK.playbackRate || 1;
    return `<div class="cante-mandos">
        <button type="button" class="cante-play" data-k-r="play" aria-label="${esc(ui(AUDK.paused ? 'Escuchar' : 'Pausa'))}">${AUDK.paused ? ICONO_PLAY : ICONO_PAUSA}</button>
        <span class="cante-pos"><span class="cante-ahora">${reloj(AUDK.currentTime || 0)}</span> / ${reloj(dur)}</span>
        <span class="cante-saltos"><button type="button" data-k-r="-10">−10 s</button><button type="button" data-k-r="-5">−5 s</button><button type="button" data-k-r="5">+5 s</button><button type="button" data-k-r="10">+10 s</button></span>
        <span class="cante-vel" role="group">${[1, 1.25, 1.5, 2].map((x) => `<button type="button" data-k-vel="${x}" aria-pressed="${x === vel}">${String(x).replace('.', ',')}×</button>`).join('')}</span>
        ${a.estado === 'cargando' ? `<span class="tenue cante-cargando">${esc(ui('Cargando…'))}</span>` : ''}
      </div>
      <div class="cante-linea idi-k-linea" role="slider" tabindex="0" aria-valuemin="0" aria-valuemax="${Math.round(dur)}" aria-valuenow="${Math.round(AUDK.currentTime || 0)}">
        <span class="cante-pista"><span class="cante-tramo expo" style="left:0;width:100%"></span></span>
        ${v && (v.tramos || []).length ? `<span class="cante-pista-voces">${v.tramos.map(([x, y, h]) => `<span class="cante-tramo v${h % 6}" style="left:${pct(x)};width:${pct(y - x)}"></span>`).join('')}</span>` : ''}
        <span class="cante-cabezal" style="left:${pct(AUDK.currentTime || 0)}"></span>
        <span class="cante-globo" hidden></span>
      </div>`;
  }
  const ICONO_PLAY = '<svg viewBox="0 0 16 16" width="14" height="14" aria-hidden="true"><path d="M4.5 2.8v10.4a.6.6 0 0 0 .9.5l8.1-5.2a.6.6 0 0 0 0-1L5.4 2.3a.6.6 0 0 0-.9.5z" fill="currentColor"/></svg>';
  const ICONO_PAUSA = '<svg viewBox="0 0 16 16" width="14" height="14" aria-hidden="true"><rect x="3.6" y="2.6" width="3" height="10.8" rx=".8" fill="currentColor"/><rect x="9.4" y="2.6" width="3" height="10.8" rx=".8" fill="currentColor"/></svg>';
  function repintarAudio() {
    const z = principal && principal.querySelector('.idi-k-audio');
    if (!z || vista !== 'clase') return;
    z.innerHTML = audioClaseHtml();
    actualizarAudio();
  }

  const hablanteEn = (tramos, t) => {
    if (!tramos || !tramos.length) return null;
    let mejor = null, dist = Infinity;
    for (const [a, b, h] of tramos) { if (t >= a && t < b) return h; const d = t < a ? a - t : t - b; if (d < dist) { dist = d; mejor = h; } if (a > t + dist) break; }
    return mejor;
  };
  /** Transcripción palabra a palabra (como el panel y el cante): párrafos que cambian con la voz y, pasado un minuto, al empezar una frase */
  function transcripcionHtml(c) {
    const ts = c.transcripciones || [];
    K.tx = [];
    if (!ts.length) return `<p class="tenue idi-mini">${esc(ui('Cuando tengas el audio, pulsa «Transcribir». Se hace en el Mac y tarda más o menos un cuarto de lo que dure la clase.'))}</p>`;
    return ts.map((t, i) => {
      const v = (c.voces || {})[t.audio];
      const nom = (h) => (v && v.nombres && v.nombres[h]) || ui('Hablante {0}', h + 1);
      const W = [];
      (t.segmentos || []).forEach((sg, si) => {
        const conP = !!(sg.palabras && sg.palabras.length);
        (conP ? sg.palabras : [[sg.t, sg.texto]]).forEach(([tt, w]) => W.push({ s: si, t: Number(tt) || 0, w, h: v ? hablanteEn(v.tramos, conP ? tt : tt + 0.3) : null }));
      });
      K.tx[i] = { audio: t.audio, W };
      const tiempo = {}; if (v) for (const [a, b, h] of v.tramos || []) tiempo[h] = (tiempo[h] || 0) + (b - a);
      const hs = v ? Object.keys(v.nombres || {}).map(Number).sort((x, y) => x - y) : [];
      const ps = [];
      W.forEach((x, k) => { const u = ps[ps.length - 1], frase = !k || W[k - 1].s !== x.s; if (!u || u.h !== x.h || (frase && x.t - u.t >= 60)) ps.push({ t: x.t, h: x.h, ks: [k] }); else u.ks.push(k); });
      return `${ts.length > 1 ? `<h4>${esc(t.audio)}</h4>` : ''}<p class="tenue idi-mini">${esc(t.audio)} · ${esc(IDI_TX[t.idioma] ? ui(IDI_TX[t.idioma]) : t.idioma || '')}</p>
        ${v ? `<p class="cante-voces">${hs.map((h) => `<span class="cante-voz-ley"><i class="cante-punto v${h % 6}"></i>${esc(nom(h))} <span class="tenue">${reloj(tiempo[h] || 0)}</span></span>`).join('')}</p>` : ''}
        <div class="cante-texto idi-k-texto" data-ktx="${i}" lang="${esc(t.idioma && t.idioma !== 'auto' ? t.idioma : c.lengua || '')}">${ps.map((p) => `<p><button type="button" class="cante-t" data-kt="${p.t}" title="${esc(ui('Escuchar desde aquí'))}">${reloj(p.t)}</button><span class="cante-p">${p.h != null
          ? `<span class="cante-voz v${p.h % 6}">${esc(nom(p.h))}</span> ` : ''}${p.ks.map((k) => `<span class="w" data-k="${k}">${esc(W[k].w)}</span>`).join(' ')}</span></p>`).join('')}</div>`;
    }).join('');
  }
  function irAudio(t, tocar) {
    if (!K.audio || K.audio.estado !== 'listo') return;
    const dur = K.audio.segundos || AUDK.duration || 0;
    AUDK.currentTime = Math.max(0, Math.min(dur, Number(t) || 0));
    if (tocar && AUDK.paused) AUDK.play().catch(() => {});
    actualizarAudio();
  }
  /** Tiempo, cabezal, botón y la palabra que suena (la vista la sigue mientras se escucha, salvo si se acaba de desplazar a mano) */
  function actualizarAudio() {
    if (!principal || vista !== 'clase' || !K.audio) return;
    const t = AUDK.currentTime || 0, dur = K.audio.segundos || AUDK.duration || 1;
    const a = principal.querySelector('.idi-k-audio .cante-ahora'); if (a) a.textContent = reloj(t);
    const cab = principal.querySelector('.idi-k-audio .cante-cabezal'); if (cab) cab.style.left = `${(Math.min(dur, t) / dur) * 100}%`;
    const b = principal.querySelector('.idi-k-audio .cante-play');
    if (b && b.dataset.estado !== String(AUDK.paused)) { b.dataset.estado = String(AUDK.paused); b.innerHTML = AUDK.paused ? ICONO_PLAY : ICONO_PAUSA; b.setAttribute('aria-label', ui(AUDK.paused ? 'Escuchar' : 'Pausa')); }
    const x = K.tx[0];
    if (!x || !x.W.length) return;
    let lo = 0, hi = x.W.length - 1, k = -1;
    while (lo <= hi) { const m = (lo + hi) >> 1; if (x.W[m].t <= t) { k = m; lo = m + 1; } else hi = m - 1; }
    if (k === K.wActual) return;
    const caja = principal.querySelector('.idi-k-texto[data-ktx="0"]');
    if (!caja) return;
    const antes = K.wActual >= 0 && caja.querySelector(`.w[data-k="${K.wActual}"]`);
    if (antes) antes.classList.remove('actual');
    K.wActual = k;
    const sp = k >= 0 && caja.querySelector(`.w[data-k="${k}"]`);
    if (!sp) return;
    sp.classList.add('actual');
    if (!AUDK.paused && Date.now() - K.desplazadoA > 4000) {
      const r = sp.getBoundingClientRect(), mm = principal.getBoundingClientRect();
      const arriba = mm.top + ((principal.querySelector('.idi-k-audio') || { offsetHeight: 0 }).offsetHeight) + 30;
      if (r.top < arriba || r.bottom > mm.bottom - 60) sp.scrollIntoView({ block: 'center', behavior: matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth' });
    }
  }
  let animando = false;
  const bucle = () => { if (AUDK.paused) { animando = false; actualizarAudio(); return; } actualizarAudio(); requestAnimationFrame(bucle); };
  AUDK.addEventListener('play', () => { if (!animando) { animando = true; requestAnimationFrame(bucle); } });
  AUDK.addEventListener('pause', actualizarAudio);
  AUDK.addEventListener('seeked', actualizarAudio);

  async function verAdjunto(fichero) {
    const c = K.clase, z = principal.querySelector('.idi-k-ver');
    if (!z) return;
    const de = (c.adjuntos || []).find((x) => x.fichero === fichero);
    if (de && de._url) {   // de prueba: desde la memoria
      if (de.tipo === 'texto') {
        const t = await fetch(de._url).then((r) => r.text()).catch(() => null);
        z.innerHTML = t != null ? `<p class="tenue idi-mini">${esc(ui('Vista previa del fichero'))}: ${esc(de.original)}</p><pre class="idi-k-pre">${esc(t)}</pre>` : `<p class="aviso">${esc(ui('Este fichero no se puede ver aquí.'))}</p>`;
      } else if (de.tipo === 'imagen') z.innerHTML = `<img class="idi-k-img" alt="${esc(de.original)}" src="${esc(de._url)}">`;
      else if (de.tipo === 'pdf') z.innerHTML = `<iframe class="idi-k-pdf" title="${esc(de.original)}" src="${esc(de._url)}"></iframe>`;
      else z.innerHTML = `<p class="tenue">${esc(ui('En VS Code, Word, RTF, Pages o HTML se pasan a texto al añadirlos; aquí, de prueba, no se pueden ver.'))}</p>`;
      return;
    }
    if (/\.(txt|md|vtt|srt|csv)$/i.test(fichero)) {
      const t = await window.Datos.texto(`${B.dir}/clases/${c.id}/adjuntos/${fichero}`);
      z.innerHTML = t != null ? `<p class="tenue idi-mini">${esc(ui('Vista previa del fichero'))}: ${esc(fichero)}</p><pre class="idi-k-pre">${esc(t)}</pre>` : `<p class="aviso">${esc(ui('Este fichero no se puede ver aquí.'))}</p>`;
    } else if (/\.(png|jpe?g|gif|webp)$/i.test(fichero)) {
      z.innerHTML = `<img class="idi-k-img" alt="${esc(fichero)}" src="/datos/${window.Datos.ruta(`${B.dir}/clases/${c.id}/adjuntos/${fichero}`)}">`;
    } else if (/\.pdf$/i.test(fichero)) {
      z.innerHTML = `<iframe class="idi-k-pdf" title="${esc(fichero)}" src="/datos/${window.Datos.ruta(`${B.dir}/clases/${c.id}/adjuntos/${fichero}`)}"></iframe>`;
    } else z.innerHTML = `<p class="tenue">${esc(ui('Este fichero no se puede ver aquí.'))}</p>`;
  }
  /** Notas, Guardar y Editar de una clase: de prueba */
  function cambiarClase(cambios) {
    K.clase = cambiarClaseDe(K.clase, cambios);
  }
  /** Cambio de prueba en cualquier clase (la de la grabación puede no ser la que está a la vista) */
  function cambiarClaseDe(c0, cambios) {
    const c = { ...c0, ...cambios };
    for (const k of Object.keys(cambios)) if (cambios[k] === undefined) delete c[k];
    PR.clases.set(c.id, c);
    return c;
  }

  // ---- clases de prueba (7/12/2026): nueva, eliminar, grabar, subir audio, transcribir, identificar voces y ficheros, como el panel
  // (media/idiomasPracticas.js); todo en memoria. Transcribir e identificar voces van por trabajos.js (avance simulado; no cambian nada).
  const idTx = (c, a) => `kt:${c.id}:${a.fichero}`;   // trabajo de transcribir un audio de una clase
  const idVz = (c, a) => `kv:${c.id}:${a.fichero}`;   // y el de identificar sus voces
  const tam = (b) => (!b ? '' : b > 1e6 ? `${(b / 1e6).toFixed(1)} MB` : `${Math.max(1, Math.round(b / 1e3))} KB`);
  const selloAhora = () => { const d = new Date(); return `${d.getFullYear()}-${dos(d.getMonth() + 1)}-${dos(d.getDate())}_${dos(d.getHours())}${dos(d.getMinutes())}${dos(d.getSeconds())}`; };
  /** Nivel del micrófono simulado (la app no usa el micrófono): una voz que sube y baja */
  const nivelSimulado = (seg) => Math.max(6, Math.min(96, Math.round(35 + 25 * Math.sin(seg * 2.1) + 18 * Math.sin(seg * 5.3 + 1) + 8 * Math.sin(seg * 13))));
  const selectorVocesK = (f) => `<select data-k-nvoces="${esc(f)}" title="${esc(ui('Cuántas voces hay en la grabación'))}">${[[0, 'Nº de voces: automático'], [2, '2 voces'], [3, '3 voces'], [4, '4 voces']]
    .map(([v, t]) => `<option value="${v}"${(Number(guardado().leer('canteNVoces', 0)) || 0) === v ? ' selected' : ''}>${esc(ui(t))}</option>`).join('')}</select>`;
  /** El audio de la clase, como pintarAudioClase del panel: cada audio con Transcribir (o su avance) e Identificar voces; Grabar y Subir */
  function gestionAudioHtml(c) {
    const T = window.Trabajos;
    if (K.grab && K.grab.clase === c.id) {
      const sg = (Date.now() - K.grab.inicio) / 1000;
      return `<h3>🔴 ${esc(ui('Grabando la clase'))} <span class="idi-k-grab-reloj">${reloj(sg)}</span></h3>
        <div class="idi-grab-nivel"><i style="width:${nivelSimulado(sg)}%"></i></div>
        <p class="tenue idi-mini">${esc(K.grab.micro || ui('Micrófono por defecto'))} · ${esc(ui('puedes seguir con Meet o Teams con normalidad'))}</p>
        <p class="idi-aviso suave">${esc(ui('Vista previa: no se graba nada (la app todavía no usa el micrófono).'))}</p>
        <p class="idi-acciones"><button type="button" class="primario" data-a="claseParar">⏹ ${esc(ui('Terminar'))}</button><button type="button" class="idi-boton" data-a="claseDescartarGrab">${esc(ui('Descartar'))}</button></p>`;
    }
    const auds = c.audios || [];
    const tsx = new Set((c.transcripciones || []).map((t) => t.audio));
    const est = T ? T.estado() : null;
    const ocupado = !est ? '' : est.identificando ? ui('Hay otra identificación de voces en marcha.') : est.transcribiendo ? ui('Espera a que termine la transcripción en marcha.') : '';
    const otra = K.grab && K.grab.clase !== c.id ? (clasesVisibles().find((x) => x.id === K.grab.clase) || {}).titulo || '' : null;
    return `<h3>🎙 ${esc(ui('Audio de la clase'))}</h3>
      ${auds.map((a) => {
        const it = idTx(c, a), iv = idVz(c, a);
        const jt = T && T.de(it), jv = T && T.de(iv);
        const tx = jt ? (jt.estado === 'en cola'
          ? `<p class="idi-progreso">${esc(ui('En cola para transcribir…'))}</p><p class="idi-acciones"><button type="button" class="idi-boton" data-k-cola="${esc(a.fichero)}">${esc(ui('Quitar de la cola'))}</button></p>`
          : `<p class="idi-progreso">${esc(ui('Transcribiendo…'))} <span data-trabajo-pct="${esc(it)}">${jt.pct} %</span></p><div class="idi-carga"><span data-trabajo-barra="${esc(it)}" style="width:${jt.pct}%"></span></div>
            <p class="idi-acciones"><button type="button" class="idi-boton" data-a="claseCancelar">${esc(ui('Cancelar'))}</button></p>`)
          + `<p class="tenue idi-mini">${esc(ui('Puedes volver atrás y seguir con otra cosa: sigue en el Mac y te aviso al terminar.'))}</p>`
          : `<p class="idi-acciones"><select data-k-idioma="${esc(a.fichero)}" title="${esc(ui('Idioma que más se habla en la clase'))}">${[[c.lengua, c.lengua === 'fr' ? 'Francés' : 'Inglés'], ['es', 'Castellano'], ['auto', 'Automático']].map(([k, n]) => `<option value="${k}">${esc(ui(n))}</option>`).join('')}</select>
            <button type="button" class="${tsx.has(a.fichero) ? 'idi-boton' : 'primario'}" data-k-transcribir="${esc(a.fichero)}">${esc(ui(tsx.has(a.fichero) ? 'Volver a transcribir' : 'Transcribir'))}</button></p>`;
        const voces = !tsx.has(a.fichero) || jt ? ''
          : jv ? `<p class="idi-progreso">👥 ${esc(ui('Identificando voces…'))} <span data-trabajo-pct="${esc(iv)}">${jv.pct} %</span></p><div class="idi-carga"><span data-trabajo-barra="${esc(iv)}" style="width:${jv.pct}%"></span></div>`
            : `<p class="idi-acciones"><button type="button" class="idi-boton" data-k-voces="${esc(a.fichero)}"${ocupado ? ` disabled title="${esc(ocupado)}"` : ''}>👥 ${esc(ui('Identificar voces'))}</button>${selectorVocesK(a.fichero)}</p>`;
        return `<div class="idi-k-aud"><div class="idi-k-aud-cab"><b>${esc(a.nombre || a.fichero)}</b><span class="tenue idi-mini">${esc(ui(a.origen === 'grabado' ? 'grabado en el Mac' : 'subido'))} · ${reloj(a.segundos || 0)}${a.bytes ? ` · ${tam(a.bytes)}` : ''}${a.prueba ? ` · ${esc(ui('de prueba'))}` : ''}</span>
          <button type="button" class="idi-x" data-k-quitar-aud="${esc(a.fichero)}" title="${esc(ui('Borrar este audio'))}" aria-label="${esc(ui('Borrar este audio'))}">✕</button></div>${tx}${voces}</div>`;
      }).join('')}
      <div class="idi-k-nuevo">${otra != null ? `<p class="tenue">${esc(ui('Se está grabando otra clase: «{0}».', otra))}</p>`
        : `<p class="idi-acciones"><button type="button" class="${auds.length ? 'idi-boton' : 'primario'}" data-a="claseGrabar">● ${esc(ui('Grabar con el Mac'))}</button>
        <select data-k-micro title="${esc(ui('Micrófono'))}"><option value="">${esc(ui('Micrófono por defecto'))}</option></select>
        <button type="button" class="idi-boton" data-a="claseSubir">⬆ ${esc(ui('Subir audio (iPhone…)'))}</button></p>`}
        <input type="file" accept="audio/*,video/*" multiple hidden data-k-subir>
        <p class="tenue idi-mini">${esc(ui('De prueba: grabar no graba nada; un audio subido se escucha desde la memoria; transcribir e identificar voces enseñan su avance, pero no cambian nada.'))}</p></div>`;
  }
  function repintarGestion() {
    const z = principal && principal.querySelector('.idi-k-gestion');
    if (!z || vista !== 'clase' || !K.clase) return;
    z.innerHTML = gestionAudioHtml(K.clase);
  }
  /** Grabar con el Mac (vista previa): el reloj y un nivel simulado; sigue aunque se cambie de vista, como en el panel */
  function empezarGrabClase() {
    const c = K.clase; if (!c || c.guardada || K.grab) return;
    const m = principal.querySelector('[data-k-micro]');
    AUDK.pause();
    K.grab = { clase: c.id, inicio: Date.now(), micro: m && m.value ? m.value : '' };
    repintarGestion();
    clearInterval(K.grabTic);
    K.grabTic = setInterval(() => {
      if (!K.grab || vista !== 'clase' || !principal) return;
      const sg = (Date.now() - K.grab.inicio) / 1000;
      const r = principal.querySelector('.idi-k-grab-reloj'); if (r) r.textContent = reloj(sg);
      const n = principal.querySelector('.idi-k-gestion .idi-grab-nivel i'); if (n) n.style.width = `${nivelSimulado(sg)}%`;
    }, 250);
  }
  function pararGrabClase(descartar) {
    const g = K.grab;
    clearInterval(K.grabTic); K.grabTic = null; K.grab = null;
    if (!g) return;
    if (descartar) { repintarGestion(); avisar(ui('Grabación descartada.')); return; }
    const c0 = (K.clase && K.clase.id === g.clase) ? K.clase : clasesVisibles().find((x) => x.id === g.clase);
    if (!c0) return;
    const c = cambiarClaseDe(c0, { audios: [...(c0.audios || []), { fichero: `grabacion-${selloAhora()}.mp3`, nombre: ui('Grabación de prueba'), origen: 'grabado', segundos: Math.round((Date.now() - g.inicio) / 1000), bytes: 0, prueba: true }] });
    if (K.clase && K.clase.id === c.id) { K.clase = c; if (c.audios.length === 1) prepararAudioClase(c); pintarClase(); }
    avisar(ui('Grabación terminada (de prueba): no hay sonido; la app todavía no graba.'));
  }
  /** Duración de un audio elegido (la lee el reproductor de la página); 0 si no se puede leer */
  function duracionDe(url) {
    return new Promise((ok) => {
      const a = new Audio(); let hecho = false;
      const fin = (d) => { if (hecho) return; hecho = true; a.removeAttribute('src'); ok(d); };
      a.preload = 'metadata';
      a.onloadedmetadata = () => fin(Number.isFinite(a.duration) ? a.duration : 0);
      a.onerror = () => fin(0);
      setTimeout(() => fin(0), 8000);
      a.src = url;
    });
  }
  /** Subir audio (de prueba): se escucha desde la memoria; no se copia nada */
  async function subirAudios(input) {
    const c = K.clase; if (!c || c.guardada) return;
    const fs = [...(input.files || [])];
    if (!fs.length) return;
    const usados = new Set((c.audios || []).map((a) => a.fichero));
    const nuevos = [];
    for (const f of fs) {
      const url = URL.createObjectURL(f);
      const seg = await duracionDe(url);
      if (!seg) { URL.revokeObjectURL(url); avisar(ui('«{0}»: la app no puede leer su sonido; no se añade.', f.name)); continue; }
      let fichero = f.name;
      for (let n = 2; usados.has(fichero); n++) fichero = f.name.replace(/(\.[^.]+)?$/, (x) => `-${n}${x}`);
      usados.add(fichero);
      nuevos.push({ fichero, nombre: f.name, origen: 'subido', segundos: Math.round(seg), bytes: f.size, prueba: true, _url: url });
    }
    if (!nuevos.length || !K.clase || K.clase.id !== c.id) return;
    const eraVacio = !(K.clase.audios || []).length;
    cambiarClase({ audios: [...(K.clase.audios || []), ...nuevos] });
    if (eraVacio) prepararAudioClase(K.clase);
    pintarClase();
    avisar(ui('Audio añadido (de prueba): se escucha desde la memoria y no se guarda.'));
  }
  function quitarAudioClase(fichero) {
    const c = K.clase; if (!c || c.guardada) return;
    const a = (c.audios || []).find((x) => x.fichero === fichero); if (!a) return;
    if (window.Trabajos) { window.Trabajos.quitar(idTx(c, a)); window.Trabajos.quitar(idVz(c, a)); }
    const cambios = { audios: c.audios.filter((x) => x !== a), transcripciones: (c.transcripciones || []).filter((t) => t.audio !== fichero) };
    if (c.voces && c.voces[fichero]) { const v = { ...c.voces }; delete v[fichero]; cambios.voces = v; }
    const eraPrimero = c.audios[0] === a;
    cambiarClase(cambios);
    if (eraPrimero) prepararAudioClase(K.clase);
    pintarClase();
    avisar(ui('Audio quitado (de prueba): tu carpeta no se toca.'));
  }
  /** Transcribir un audio de la clase (de prueba: trabajos.js, con la cola del cante y el oral) */
  function transcribirClase(fichero) {
    const c = K.clase, T = window.Trabajos; if (!c || !T) return;
    const a = (c.audios || []).find((x) => x.fichero === fichero); if (!a) return;
    T.transcribir({ id: idTx(c, a), codigo: c.titulo, que: `clase «${c.titulo}»`, ir: dir({ clase: c.id }), duracion: a.segundos });
  }
  function vocesClase(fichero) {
    const c = K.clase, T = window.Trabajos; if (!c || !T) return;
    const a = (c.audios || []).find((x) => x.fichero === fichero); if (!a) return;
    const sel = principal.querySelector(`[data-k-nvoces="${CSS.escape(fichero)}"]`);
    const r = T.identificar({ id: idVz(c, a), codigo: c.titulo, que: `clase «${c.titulo}»`, ir: dir({ clase: c.id }), duracion: a.segundos, n: sel ? Number(sel.value) || 0 : 0 });
    if (!r.ok) avisar(ui(r.error));
  }
  /** Añadir ficheros (de prueba): se ven desde la memoria (texto, imagen o PDF) */
  function adjuntarFicheros(input) {
    const c = K.clase; if (!c || c.guardada) return;
    const fs = [...(input.files || [])]; if (!fs.length) return;
    const tipoDe = (n) => (/\.(png|jpe?g|gif|webp|heic)$/i.test(n) ? 'imagen' : /\.pdf$/i.test(n) ? 'pdf' : /\.(txt|md|vtt|srt|csv)$/i.test(n) ? 'texto' : 'documento');
    const nuevos = fs.map((f) => ({ fichero: `${selloAhora()}-${f.name}`, original: f.name, tipo: tipoDe(f.name), bytes: f.size, prueba: true, _url: URL.createObjectURL(f) }));
    cambiarClase({ adjuntos: [...(c.adjuntos || []), ...nuevos] });
    pintarClase();
    avisar(ui('Ficheros añadidos (de prueba): no se guardan.'));
  }
  /** + Nueva clase: tema, profesor y fecha, como el panel; la clase es de prueba */
  function nuevaClase() {
    const hoy = new Date();
    const iso = `${hoy.getFullYear()}-${dos(hoy.getMonth() + 1)}-${dos(hoy.getDate())}`;
    const profe = (st.mas.ultimoProfe || {})[lengua()] || '';
    dialogo(`<h3>👩‍🏫 ${esc(ui('Nueva clase'))} · ${esc(nomL(lengua()))}</h3>
      <div class="idi-form idi-dlg-form">
        <label>${esc(ui('Tema o título'))} <input type="text" data-k="titulo" placeholder="${esc(ui('Por ejemplo: resumen oral sobre la inflación'))}"></label>
        <label>${esc(ui('Profesor o profesora'))} <input type="text" data-k="profesor" value="${esc(profe)}"></label>
        <label>${esc(ui('Fecha'))} <input type="date" data-k="fecha" value="${iso}"></label></div>
      <p class="tenue idi-mini">${esc(ui('De prueba: la clase vive en la memoria de la app y no se guarda.'))}</p>
      <p class="idi-acciones"><button type="button" class="primario" data-dlg="crear">${esc(ui('Crear'))}</button><button type="button" class="idi-boton" data-dlg="no">${esc(ui('Cancelar'))}</button></p>`,
    (fondo, b) => {
      if (b !== 'crear') return true;
      const v = {};
      fondo.querySelectorAll('[data-k]').forEach((i) => { v[i.dataset.k] = i.value; });
      crearClase(v);
      return true;
    });
  }
  function crearClase(v) {
    const f = v.fecha ? new Date(`${v.fecha}T12:00:00`) : new Date();
    const ahora = new Date();
    const slug = M && M.I && M.I.slug ? M.I.slug(v.titulo || v.profesor) : 'clase';
    let id = `${f.getFullYear()}-${dos(f.getMonth() + 1)}-${dos(f.getDate())}_${dos(ahora.getHours())}${dos(ahora.getMinutes())}_${lengua()}-${slug}`;
    const base = id;
    for (let n = 2; clasesVisibles().some((c) => c.id === id) || PR.clases.has(id); n++) id = `${base}-${n}`;
    const c = { id, lengua: lengua(), titulo: String(v.titulo || '').trim() || ui('Clase'), profesor: String(v.profesor || '').trim(), fecha: f.toISOString(),
      notas: '', adjuntos: [], audios: [], transcripciones: [], creada: ahora.toISOString(), nueva: true };
    PR.clases.set(id, c);
    st.mas.ultimoProfe = { ...(st.mas.ultimoProfe || {}), [lengua()]: c.profesor };
    recordar();
    K.clase = null;
    ir({ clase: id });
    setTimeout(() => avisar(ui('Clase creada (de prueba): no se guarda.')), 60);
  }
  /** Eliminar (con su pregunta): la de la carpeta se quita de la lista (la carpeta no se toca); la creada aquí desaparece */
  async function eliminarClase() {
    const c = K.clase; if (!c) return;
    const si = c.nueva ? await preguntar(ui('¿Quitar la clase de prueba «{0}»?', c.titulo), ui('Se creó aquí y no está en tu carpeta.'), ui('Eliminar'))
      : await preguntar(ui('¿Eliminar la clase «{0}»?', c.titulo), `${ui('En VS Code, su carpeta (audio, ficheros y transcripción) iría a la Papelera del Mac.')} ${ui('Aquí es de prueba: tu carpeta no se toca.')}`, ui('Eliminar'));
    if (!si) return;
    const T = window.Trabajos;
    if (T) for (const a of c.audios || []) { T.quitar(idTx(c, a)); T.quitar(idVz(c, a)); }
    if (K.grab && K.grab.clase === c.id) { clearInterval(K.grabTic); K.grabTic = null; K.grab = null; }
    AUDK.pause();
    if (c.nueva) PR.clases.delete(c.id); else PR.clasesFuera.add(c.id);
    K.clase = null;
    ir({ vista: 'clases' });
    setTimeout(() => avisar(ui(c.nueva ? 'Clase de prueba quitada.' : 'Clase eliminada (de prueba): tu carpeta no se toca.')), 60);
  }

  // ---------------------------------------------------------------- ventanitas (la envoltura de la app no enseña los confirm() del navegador)
  /** Una ventanita encima de la pantalla; alPulsar(fondo, valor del botón data-dlg) devuelve false para dejarla abierta */
  function dialogo(html, alPulsar) {
    document.querySelectorAll('.idi-dlg-fondo').forEach((x) => x.remove());
    const fondo = document.createElement('div');
    fondo.className = 'idi-dlg-fondo';
    fondo.innerHTML = `<div class="idi-dlg" role="dialog">${html}</div>`;
    document.body.appendChild(fondo);
    const cerrar = () => { fondo.remove(); if (fondo.alCerrar) fondo.alCerrar(); };
    fondo.addEventListener('click', (e) => {
      if (e.target === fondo) { cerrar(); return; }
      const b = e.target.closest('[data-dlg]');
      if (b && alPulsar(fondo, b.dataset.dlg) !== false) cerrar();
    });
    fondo.addEventListener('keydown', (e) => {
      if (e.key === 'Escape') { e.stopPropagation(); cerrar(); return; }
      if (e.key === 'Enter' && e.target.matches('input')) { e.preventDefault(); const p = fondo.querySelector('[data-dlg].primario'); if (p) p.click(); }
    });
    const foco = fondo.querySelector('input') || fondo.querySelector('[data-dlg="no"]') || fondo.querySelector('[data-dlg]');
    if (foco) foco.focus();
    return fondo;
  }
  /** Pregunta de sí o no → promesa de true o false (cerrarla sin contestar es no) */
  function preguntar(texto, detalle, boton) {
    return new Promise((resolver) => {
      let dicho = false;
      const fondo = dialogo(`<p><b>${esc(texto)}</b></p>${detalle ? `<p class="tenue">${esc(detalle)}</p>` : ''}
        <p class="idi-acciones"><button type="button" class="primario" data-dlg="si">${esc(boton)}</button><button type="button" class="idi-boton" data-dlg="no">${esc(ui('Cancelar'))}</button></p>`,
      (f, v) => { dicho = true; resolver(v === 'si'); return true; });
      fondo.alCerrar = () => { if (!dicho) { dicho = true; resolver(false); } };
    });
  }

  // ---------------------------------------------------------------- biblioteca de textos (como biblioteca() de idiomasPracticas.js)
  async function leerBiblioteca(l) {
    const idx = await leerPaquete(l, 'textos.json');
    const xs = (idx && idx.textos) || [];
    const hechos = textosHechos();
    const nivel = nivelDecl(l);
    const lista = xs.map((t) => ({ ...t, hecho: hechos[t.id] || null }));
    const ultimos = Object.values(hechos).filter((r) => r.lengua === l).sort((a, b) => (b.ultima || '').localeCompare(a.ultima || '')).slice(0, 3).map((r) => r.campo);
    const n = M.I.nivelNum(nivel);
    const cand = lista.filter((t) => [n, n + 1].includes(M.I.nivelNum(t.nivel))).sort((a, b) =>
      (a.hecho ? 1 : 0) - (b.hecho ? 1 : 0) || (ultimos.includes(a.campo) ? 1 : 0) - (ultimos.includes(b.campo) ? 1 : 0)
      || ((a.hecho || {}).ultima || '').localeCompare((b.hecho || {}).ultima || '') || ((a.tipo === 'prensa' ? 0 : 1) - (b.tipo === 'prensa' ? 0 : 1)));
    return { l, modo: modo(), textos: lista, recomendado: cand[0] ? cand[0].id : (lista[0] && lista[0].id), nivel };
  }
  async function pintarBiblioteca() {
    const l = lengua(), md = st.modo === 'escucha' ? 'escucha' : 'lectura';
    principal.innerHTML = marco('idi-v-bib', `<div class="idi-barra"><a href="${dir()}" class="idi-volver">← ${esc(ui('Inicio'))}</a>
        <h2>${md === 'escucha' ? '🎧' : '📖'} ${esc(ui(md === 'escucha' ? 'Comprensión auditiva' : 'Comprensión lectora'))}</h2>
        <div class="segmentos idi-der-auto" role="group">${[['lectura', '📖', 'Comprensión lectora'], ['escucha', '🎧', 'Comprensión auditiva']].map(([k, i, n]) => `<button type="button" data-modo="${k}" aria-pressed="${k === md}">${i} ${esc(ui(n))}</button>`).join('')}</div></div>
      ${bandaPrueba()}
      <p class="idi-ayuda">${esc(md === 'escucha'
    ? ui('Como en el examen escrito: una voz te lee el texto (no lo ves), tomas notas y luego escribes el resumen en la lengua del texto. Después puedes contestar preguntas, hacer un dictado y ver el texto.')
    : ui('Lees el texto, tomas notas y escribes un resumen en la lengua del texto. Después puedes contestar preguntas de comprensión y repasar el vocabulario.'))}</p>
      <div class="idi-bib"><p class="cargando">${esc(ui('Cargando la biblioteca…'))}</p></div>`);
    if (!BIB || BIB.l !== l || BIB.modo !== modo()) BIB = await leerBiblioteca(l);
    else { const h = textosHechos(); BIB.textos = BIB.textos.map((t) => ({ ...t, hecho: h[t.id] || null })); }
    if (vista !== 'biblioteca') return;
    pintarListaBib();
  }
  function pintarListaBib() {
    const z = principal.querySelector('.idi-bib');
    if (!z || !BIB) return;
    const f = st.bib;
    if (!BIB.textos.length) { z.innerHTML = `<p class="vacio">${esc(ui('La biblioteca de este idioma aún no está en el paquete: ejecuta «Sincronizar».'))}</p>`; return; }
    const nvU = NIVELES.indexOf(BIB.nivel);
    const xs = BIB.textos.slice().sort((a, b) => Math.abs(NIVELES.indexOf(a.nivel) - nvU) - Math.abs(NIVELES.indexOf(b.nivel) - nvU) || (ORDEN_TIPO[a.tipo] || 0) - (ORDEN_TIPO[b.tipo] || 0))
      .filter((t) => (!f.nivel || t.nivel === f.nivel) && (!f.campo || t.campo === f.campo) && (!f.tipo || t.tipo === f.tipo) && (f.hechos === 'todos' || (f.hechos === 'nuevos' ? !t.hecho : !!t.hecho)));
    const campos = [...new Set(BIB.textos.map((t) => t.campo).filter(Boolean))].sort((a, b) => ui(a).localeCompare(ui(b), loc()));
    const rec = BIB.textos.find((t) => t.id === BIB.recomendado);
    z.innerHTML = `${rec ? `<section class="idi-rec"><h3>${esc(ui('Te propongo'))}</h3>${cartaTexto(rec, true)}</section>` : ''}
      <div class="idi-filtros">
        <select data-f="nivel"><option value="">${esc(ui('Todos los niveles'))}</option>${NIVELES.map((n) => `<option ${f.nivel === n ? 'selected' : ''}>${n}</option>`).join('')}</select>
        <select data-f="campo"><option value="">${esc(ui('Todos los temas'))}</option>${campos.map((c) => `<option value="${esc(c)}" ${f.campo === c ? 'selected' : ''}>${esc(ui(c))}</option>`).join('')}</select>
        <select data-f="tipo"><option value="">${esc(ui('Todos los tipos'))}</option>${[['prensa', 'Prensa (análisis)'], ['noticia', 'Noticias'], ['divulgacion', 'Divulgación'], ['enciclopedia', 'Enciclopedia']].map(([k, v]) => `<option value="${k}" ${f.tipo === k ? 'selected' : ''}>${esc(ui(v))}</option>`).join('')}</select>
        <select data-f="hechos">${[['todos', 'Hechos y sin hacer'], ['nuevos', 'Sin hacer'], ['hechos', 'Ya hechos']].map(([k, v]) => `<option value="${k}" ${f.hechos === k ? 'selected' : ''}>${esc(ui(v))}</option>`).join('')}</select>
        <span class="tenue">${esc(xs.length === 1 ? ui('{0} texto', 1) : ui('{0} textos', xs.length))}</span></div>
      <div class="idi-textos">${xs.map((t) => cartaTexto(t)).join('') || `<p class="vacio">${esc(ui('Ningún texto con esos filtros.'))}</p>`}</div>`;
  }
  function cartaTexto(t, grande) {
    const h = t.hecho;
    const ult = (xs) => (xs && xs.length ? xs[xs.length - 1] : null);
    const nr = ult(h && h.resumen), nc = ult(h && h.comprension);
    const tipo = TIPO_TXT[t.tipo] ? `${TIPO_TXT[t.tipo][0]} ${ui(TIPO_TXT[t.tipo][1])}` : '';
    return `<button type="button" class="idi-ctexto n-${t.nivel}${grande ? ' grande' : ''}${h ? ' hecho' : ''}" data-texto="${esc(t.id)}">
      <span class="idi-carta-fila"><span class="idi-chip-niv">${t.nivel}</span><span class="idi-chip-bloque">${esc(t.campo ? ui(t.campo) : '')}</span>
        <span class="tenue">${esc(tipo)}</span>${t.audio ? `<span title="${esc(ui('Con audio original'))}">🎙</span>` : ''}<span class="tenue idi-der-auto">${esc(ui('{0} palabras · {1} min', t.palabras, Math.round(t.palabras / 140)))}</span></span>
      <h4 lang="${BIB ? BIB.l : ''}">${esc(t.titulo)}</h4>${enL() ? '' : `<span class="idi-ctexto-es">${esc(t.titulo_es || '')}</span>`}
      ${!enL() && (grande || t.resumen_es) ? `<span class="idi-carta-desc">${esc(t.resumen_es || '')}</span>` : ''}
      <span class="idi-ctexto-pie"><span class="tenue">${esc(t.fuente)}</span>
        ${h ? `<span>✓ ${h.veces || 1}×${nr != null ? ` · ${esc(ui('resumen {0}/10', nr))}` : ''}${nc != null ? ` · ${esc(ui('preguntas {0} %', Math.round(nc * 100)))}` : ''}</span>` : ''}</span></button>`;
  }
  /** Antes de empezar: longitud y actividades (como prepararTexto del panel) */
  function prepararTexto(id) {
    const t = BIB.textos.find((x) => x.id === id); if (!t) return;
    const conf = st.conf;
    document.querySelectorAll('.idi-dlg-fondo').forEach((x) => x.remove());
    const fondo = document.createElement('div');
    fondo.className = 'idi-dlg-fondo';
    fondo.innerHTML = `<div class="idi-dlg" role="dialog" aria-label="${esc(t.titulo)}">
      <h3>${st.modo === 'escucha' ? '🎧' : '📖'} ${esc(t.titulo)}</h3><p class="tenue">${enL() ? '' : `${esc(t.titulo_es || '')} · `}${t.nivel} · ${esc(nPal(t.palabras))} · ${esc(t.fuente)}</p>
      <div class="idi-dlg-fila"><span>${esc(ui('Longitud'))}</span><div class="segmentos">${LONG.map(([k, n, d]) => `<button type="button" data-long="${k}" aria-pressed="${conf.longitud === k}" title="${esc(ui(d))}">${esc(ui(n))}<small> ${esc(ui(d))}</small></button>`).join('')}</div></div>
      <p class="idi-mini tenue">${esc(ui('Se corta siempre por párrafos enteros, desde el principio.'))}</p>
      <div class="idi-dlg-fila"><span>${esc(ui('Actividades'))}</span><div class="idi-checks">
        <label><input type="checkbox" data-act="resumen" ${conf.resumen ? 'checked' : ''}> ${esc(ui('Resumen escrito'))}</label>
        <label><input type="checkbox" data-act="preguntas" ${conf.preguntas ? 'checked' : ''}> ${esc(ui('Preguntas de comprensión'))}</label></div></div>
      <p class="idi-acciones"><button type="button" class="primario" data-dlg="empezar">${esc(ui('Empezar'))}</button><button type="button" class="idi-boton" data-dlg="cancelar">${esc(ui('Cancelar'))}</button></p></div>`;
    document.body.appendChild(fondo);
    const cerrar = () => fondo.remove();
    fondo.addEventListener('mousedown', (e) => { if (e.target === fondo) cerrar(); });
    fondo.addEventListener('keydown', (e) => { if (e.key === 'Escape') { e.stopPropagation(); cerrar(); } });
    fondo.querySelectorAll('[data-long]').forEach((b) => b.addEventListener('click', () => { conf.longitud = b.dataset.long; fondo.querySelectorAll('[data-long]').forEach((x) => x.setAttribute('aria-pressed', String(x === b))); }));
    fondo.querySelectorAll('[data-act]').forEach((c) => c.addEventListener('change', () => { conf[c.dataset.act] = c.checked; }));
    fondo.querySelector('[data-dlg="cancelar"]').addEventListener('click', cerrar);
    fondo.querySelector('[data-dlg="empezar"]').addEventListener('click', async () => {
      recordar();
      cerrar();
      await abrirTexto(t, conf);
    });
    fondo.querySelector('[data-dlg="empezar"]').focus();
  }
  /** Un texto de la biblioteca listo para practicar (como abrir() de idiomasPracticas.js): sus párrafos hasta la longitud pedida y lo suyo */
  async function textoParaPracticar(l, id, longitud) {
    const t = await leerPaquete(l, `textos/${id.split('.').slice(2).join('.')}.json`);
    if (!t) return null;
    const r = M.X.recortar(t, longitud === 'completo' ? 'completo' : longitud || 'estandar');
    return { id: t.id, lengua: l, titulo: t.titulo, titulo_es: t.titulo_es, nivel: t.nivel, campo: t.campo, tipo: t.tipo, fuente: t.fuente || {}, parrafos: r.parrafos, k: r.k,
      total: t.parrafos.length, entero: r.entero, palabras: r.palabras, extension: M.X.extensionResumen(r.palabras), preguntas: r.preguntas, glosario: r.glosario,
      tribunal: t.tribunal || [], resumenModelo: r.resumenModelo, ideas: r.ideas || [] };
  }
  async function abrirTexto(ix, conf) {
    const l = BIB.l;
    const texto = await textoParaPracticar(l, ix.id, conf.longitud);
    if (!texto) { avisar(ui('Texto no encontrado. Ejecuta «Sincronizar» para actualizar el paquete de idiomas.')); return; }
    const etapas = [st.modo === 'escucha' ? 'escuchar' : 'leer'];
    if (conf.resumen) etapas.push('resumen');
    if (conf.preguntas && texto.preguntas.length) etapas.push('preguntas');
    etapas.push('final');
    TX = { texto, modo: st.modo === 'escucha' ? 'escucha' : 'lectura', etapas, e: 0, notas: '', resumen: '', t0: Date.now(), respuestas: {}, resultados: {}, verTexto: st.modo !== 'escucha', conf: { ...conf } };
    ir({ vista: 'texto' });
  }

  // ---------------------------------------------------------------- un texto: etapas
  const NOMBRE_ETAPA = { leer: 'Lectura', escuchar: 'Escucha', resumen: 'Resumen', preguntas: 'Preguntas', final: 'Resultado' };
  const etapa = () => TX.etapas[TX.e];
  const parrafosHtml = (x, marcar) => x.parrafos.map((p, i) => `<p class="idi-par${marcar === i ? ' marcado' : ''}" data-par="${i}"><span class="idi-par-n">${i + 1}</span>${esc(p)}</p>`).join('');
  const notasHtml = (ayuda) => `<section class="idi-caja idi-notas"><h3>📝 ${esc(ui('Notas'))}</h3><textarea class="idi-tx-notas" rows="12" placeholder="${esc(ayuda)}">${esc(TX.notas)}</textarea></section>`;
  function pintarTexto() {
    if (!TX) { ir({ vista: 'biblioteca' }); return; }
    const x = TX.texto, l = x.lengua;
    principal.innerHTML = marco('idi-v-texto', `<div class="idi-barra"><button type="button" class="idi-enlace idi-volver" data-a="salirTexto">← ${esc(ui('Salir'))}</button>
        <h2 lang="${l}">${TX.modo === 'escucha' ? '🎧' : '📖'} ${esc(x.titulo)}</h2><span class="idi-chip-niv n-${x.nivel}">${x.nivel}</span>
        <span class="tenue">${esc(nPal(x.palabras))}${x.entero ? '' : ` · ${esc(ui('{0} de {1} párrafos', x.k, x.total))}`}</span>
        <span class="idi-der-auto tenue">⏱ <span class="idi-t-reloj">${reloj((Date.now() - TX.t0) / 1000)}</span></span></div>
      ${bandaPrueba()}
      <ol class="idi-etapas">${TX.etapas.map((e, i) => `<li class="${i < TX.e ? 'hecha' : i === TX.e ? 'actual' : ''}">${esc(ui(NOMBRE_ETAPA[e]))}</li>`).join('')}</ol>
      <div class="idi-etapa"></div>`);
    const z = principal.querySelector('.idi-etapa');
    ({ leer: eLeer, escuchar: eEscuchar, resumen: eResumen, preguntas: ePreguntas, final: eFinal })[etapa()](z);
    clearInterval(tic);
    tic = setInterval(() => { const r = principal && principal.querySelector('.idi-t-reloj'); if (!r || !TX) { clearInterval(tic); return; } r.textContent = reloj((Date.now() - TX.t0) / 1000); }, 1000);
    principal.scrollTop = 0;
  }
  const siguienteEtapa = () => { pararVoz(); TX.e += 1; pintarTexto(); };

  function eLeer(z) {
    const x = TX.texto, l = x.lengua;
    z.innerHTML = `<div class="idi-p-dos">
      <section class="idi-caja idi-lectura" lang="${l}">${vozDisponible() ? `<p class="idi-acciones"><button type="button" class="idi-boton" data-voz-leer>🔊 ${esc(ui('Escucharlo'))}</button>${selectorVelocidad()}</p>` : ''}${parrafosHtml(x)}
        <p class="idi-fuente tenue">${esc(ui('Fuente:'))} ${x.fuente.url ? `<a href="${esc(x.fuente.url)}" target="_blank" rel="noopener">${esc(x.fuente.nombre)}</a>` : esc(x.fuente.nombre || '')} · ${esc(x.fuente.licencia || '')}${x.fuente.autor ? ` · ${esc(x.fuente.autor)}` : ''}</p></section>
      <div>${notasHtml(ui('Ideas principales, datos, conectores… Te servirán para el resumen.'))}
        <p class="idi-acciones"><button type="button" class="primario" data-a="siguienteEtapa">${esc(ui('He terminado de leer'))} →</button></p></div></div>`;
  }
  /** Escucha: la voz del sistema lee el texto frase a frase (sin verlo), con pausa, frase anterior y velocidad */
  function eEscuchar(z) {
    const x = TX.texto;
    if (!LECTOR.frases || LECTOR.de !== x) LECTOR.cargar(x);
    z.innerHTML = `<div class="idi-p-dos">
      <section class="idi-caja idi-escucha"><h3>🎧 ${esc(ui('Escucha'))}</h3>
        ${vozDisponible() ? `<p class="idi-acciones"><button type="button" class="primario" data-voz-play>▶ ${esc(ui('Escuchar'))}</button><button type="button" class="idi-boton" data-voz-atras>⏮ ${esc(ui('Frase anterior'))}</button>${selectorVelocidad()}</p>
        <div class="idi-escucha-barra"><i style="width:0%"></i></div><p class="tenue idi-mini idi-escucha-pos"></p>
        <p class="tenue idi-mini">${esc(ui('La voz es la del sistema (la neuronal de Piper sigue en VS Code).'))}</p>` : `<p class="aviso">${esc(ui('Este Mac no tiene voz del sistema para leer el texto.'))}</p>`}
        <p class="idi-acciones"><button type="button" class="idi-boton" data-ver-texto>${esc(ui(TX.verTexto ? 'Ocultar el texto' : 'Ver el texto'))}</button></p>
        ${TX.verTexto ? `<div class="idi-lectura compacta" lang="${x.lengua}">${parrafosHtml(x)}</div>` : ''}</section>
      <div>${notasHtml(ui('Ideas principales, datos, conectores… Te servirán para el resumen.'))}
        <p class="idi-acciones"><button type="button" class="primario" data-a="siguienteEtapa">${esc(ui('He terminado de escuchar'))} →</button></p></div></div>`;
    LECTOR.pintar();
  }
  const selectorVelocidad = () => `<select class="idi-vel" data-vel title="${esc(ui('Velocidad de lectura'))}">${VELOCIDADES.map((v) => `<option value="${v}" ${LECTOR.velocidad === v ? 'selected' : ''}>${v === 1 ? esc(ui('normal')) : `× ${v}`}</option>`).join('')}</select>`;

  function eResumen(z) {
    const x = TX.texto, l = x.lengua;
    const [min, max] = x.extension;
    const verTexto = TX.modo === 'lectura' && TX.verTexto;
    const cp = TX.comparar ? M.X.copiado(x.parrafos.join('\n'), TX.resumen) : null;
    z.innerHTML = `<div class="idi-p-dos">
      <section class="idi-caja">
        <h3>✍️ ${esc(ui('Tu resumen'))} <span class="tenue idi-mini">${esc(ui(l === 'fr' ? 'en francés' : 'en inglés'))} · ${esc(ui('{0}–{1} palabras', min, max))}</span></h3>
        <p class="idi-ayuda">${esc(ui('Con tus palabras, sin opiniones propias, en registro formal. Puedes usar el diccionario (📚, a la derecha), como en el examen.').replace(/\s*\([^)]*\)/, ''))}</p>
        <textarea class="idi-resumen" rows="14" lang="${l}" spellcheck="false" placeholder="${l === 'fr' ? 'Ce texte traite de…' : 'The text deals with…'}">${esc(TX.resumen)}</textarea>
        <div class="idi-contador"><span class="idi-cuenta"></span></div>
        <p class="idi-mini tenue">${esc(ui('Vista previa: «Corregir mi resumen» enseña sus pasos y comprueba que trata del texto; LanguageTool y el modelo local siguen en VS Code.'))}</p>
        <p class="idi-acciones"><button type="button" class="${TX.corr && TX.corr.hecho ? 'idi-boton' : 'primario'}" data-a="corregirResumen" ${TX.corr ? 'disabled' : ''}>${esc(ui('Corregir mi resumen'))}</button>
          <button type="button" class="idi-boton" data-a="compararResumen">${esc(ui('Comparar con el resumen modelo'))}</button>
          <button type="button" class="${TX.corr && TX.corr.hecho ? 'primario' : 'idi-boton'}" data-a="siguienteEtapa" ${TX.corr && !TX.corr.hecho ? 'disabled' : ''}>${esc(ui(TX.corr && TX.corr.hecho ? 'Seguir' : 'Seguir sin corregir'))} →</button></p>
        <div class="idi-tx-corr">${corrResumenHtml()}</div>
        ${TX.comparar ? `<div class="idi-ver-bloque"><h5>${esc(ui('Resumen modelo'))}</h5>${x.resumenModelo ? `<p lang="${l}">${esc(x.resumenModelo)}</p>` : `<p class="tenue">${esc(ui('El resumen modelo solo está con el texto completo.'))}</p>`}</div>
          <div class="idi-ver-bloque"><h5>${esc(ui('Copiado del texto (5 palabras seguidas o más):'))}</h5>${cp.fragmentos.length ? `<ul>${cp.fragmentos.map((fr) => `<li class="idi-copiado" lang="${l}">${esc(fr)}</li>`).join('')}</ul>` : `<p>${esc(ui('Nada copiado del texto: bien.'))}</p>`}</div>` : ''}
      </section>
      <div>${TX.modo === 'lectura' ? `<section class="idi-caja"><h3>📖 ${esc(ui('Texto'))} <button type="button" class="idi-mini-btn" data-ver-texto>${esc(verTexto ? ui('Ocultar') : ui('Mostrar'))}</button></h3>
          ${verTexto ? `<div class="idi-lectura compacta" lang="${l}">${parrafosHtml(x)}</div>` : `<p class="tenue idi-mini">${esc(ui('Oculto: resume de memoria y con tus notas, como en el examen.'))}</p>`}</section>` : ''}
        ${notasHtml('')}</div></div>`;
    contarResumen();
    const ta = z.querySelector('.idi-resumen'); if (ta && !TX.comparar) ta.focus();
  }
  /**
   * «Corregir mi resumen» (de prueba): los pasos de la corrección del panel (LanguageTool, el modelo local) en unos segundos y, de verdad,
   * los controles objetivos de idiomasTextos.js (controlResumen; fuera de tema → 0). Queda en «Mis escritos» para valorarlo con la rúbrica.
   */
  function corregirResumen() {
    if (!TX || TX.corr) return;
    const ta = principal.querySelector('.idi-resumen'); if (ta) TX.resumen = ta.value;
    const texto = String(TX.resumen || '').trim();
    if (palabras(texto) < 20) { avisar(ui('Escribe al menos unas frases (20 palabras) para poder corregirlo.')); return; }
    const tx = TX, vel = Math.max(1, Number(window.TCEE_PRUEBA_RAPIDEZ) || 1);
    const repintar = () => { if (TX === tx && etapa() === 'resumen' && vista === 'texto') conservarScroll(() => eResumen(principal.querySelector('.idi-etapa'))); };
    tx.corr = { paso: 'lt' };
    repintar();
    setTimeout(() => {
      if (TX !== tx) return;
      tx.corr.paso = 'modelo'; repintar();
      setTimeout(() => { if (TX === tx) { terminarCorrResumen(tx, texto); repintar(); } }, 1400 / vel);
    }, 900 / vel);
  }
  function terminarCorrResumen(tx, texto) {
    const x = tx.texto, X = M.X;
    const e = { id: `${selloAhora()}_resumen`, fecha: new Date().toISOString(), lengua: x.lengua, clase: 'resumen', modo: tx.modo, texto, palabras: palabras(texto),
      textoId: x.id, titulo: x.titulo, k: x.k, extension: x.extension, ideas: x.ideas || [], resumenModelo: x.resumenModelo || '',
      copiado: X.copiado(x.parrafos.join('\n'), texto), errores: null, avisos: [ui('LanguageTool sigue en VS Code: sin corrección gramatical automática en la app.')], prueba: true };
    if (X.controlResumen) {
      const control = X.controlResumen({ lengua: x.lengua, texto: x.parrafos.join('\n\n'), ideas: e.ideas, resumen: texto, extension: x.extension });
      e.control = control;
      if (control.fueraDeTema) {
        const r = X.ajustarResumen(null, control, e.ideas, idiomaUI());
        e.valoracion = r.valoracion; e.nota = r.nota; e.ideasEstado = r.ideasEstado; e.avisos.push(...r.avisos);
      } else e.avisos.push(ui('El modelo local sigue en VS Code: valora tú las ideas y la rúbrica.'));
    } else e.avisos.push(ui('El modelo local sigue en VS Code: valora tú las ideas y la rúbrica.'));
    PR.escritos.set(e.id, e);
    tx.corr = { hecho: true, id: e.id, nota: e.nota, avisos: e.avisos };
    ponerBandaPrueba();
  }
  function corrResumenHtml() {
    const c = TX && TX.corr; if (!c) return '';
    if (!c.hecho) return `<p class="idi-progreso">⏳ ${esc(ui(c.paso === 'lt' ? 'Revisando la gramática y la ortografía con LanguageTool…' : 'Valorando con el modelo local (puede tardar uno o dos minutos)…'))} <span class="tenue idi-mini">${esc(ui('(de prueba)'))}</span></p>`;
    return `<div class="idi-ver-bloque"><h5>✍️ ${esc(ui('Corrección'))}${c.nota != null ? ` <span class="idi-nota-grande">${c.nota}<small>/10</small></span>` : ''}</h5>
      ${c.avisos.map((a) => `<p class="idi-aviso suave">${esc(a)}</p>`).join('')}
      <p class="idi-acciones"><a class="idi-boton" href="${dir({ vista: 'escrito', id: c.id })}">${esc(ui('Valorarlo con la rúbrica'))} →</a> <span class="tenue idi-mini">${esc(ui('(en Mis escritos)'))}</span></p></div>`;
  }
  function contarResumen() {
    const ta = principal.querySelector('.idi-resumen'), c = principal.querySelector('.idi-cuenta');
    if (!ta || !c || !TX) return;
    const [min, max] = TX.texto.extension, n = palabras(ta.value);
    c.textContent = nPal(n);
    c.className = `idi-cuenta ${n < min ? 'corto' : n > max ? 'largo' : 'bien'}`;
    TX.resumen = ta.value;
  }

  function ePreguntas(z) {
    const x = TX.texto, l = x.lengua;
    const tipoTxt = { vf: 'Verdadero / falso', eleccion: 'Elige', vocabulario: 'Vocabulario', abierta: 'Respuesta breve' };
    z.innerHTML = `<div class="idi-p-dos">
      <section class="idi-caja"><h3>❓ ${esc(ui('Preguntas de comprensión'))}</h3>
        ${x.preguntas.map((p, i) => {
          const r = TX.resultados[p.id], resp = TX.respuestas[p.id] || '';
          let campo;
          if (p.tipo === 'vf') campo = `<div class="segmentos">${[['V', 'Verdadero'], ['F', 'Falso'], ['ND', 'No se dice']].map(([k, n]) => `<button type="button" data-resp="${k}" aria-pressed="${resp === k}" class="${r ? (r.correcta === k ? 'ok' : resp === k ? 'mal' : '') : ''}" ${r ? 'disabled' : ''}>${esc(ui(n))}</button>`).join('')}</div>`;
          else if (p.tipo === 'eleccion') campo = `<div class="idi-opciones">${(p.opciones || []).map((o) => `<button type="button" data-resp="${esc(o)}" aria-pressed="${resp === o}" class="${r ? ((r.respuestas || []).includes(o) ? 'ok' : resp === o ? 'mal' : '') : ''}" ${r ? 'disabled' : ''} lang="${l}">${esc(o)}</button>`).join('')}</div>`;
          else if (p.tipo === 'abierta') campo = `<textarea rows="3" data-escribe lang="${l}" ${r ? 'disabled' : ''}>${esc(resp)}</textarea>`;
          else campo = `<input type="text" data-escribe autocomplete="off" spellcheck="false" lang="${l}" value="${esc(resp)}" ${r ? 'disabled' : ''}>`;
          return `<div class="idi-preg ${r ? (r.ok ? 'ok' : r.parcial ? 'parcial' : r.autoevaluar && !r.autoevaluado ? '' : 'mal') : ''}" data-preg="${esc(p.id)}">
            <div class="idi-preg-cab"><b>${i + 1}.</b> <span class="idi-ej-tipo">${esc(tipoTxt[p.tipo] ? ui(tipoTxt[p.tipo]) : p.tipo)}</span> <span class="tenue idi-mini">${esc(ui('párrafo {0}', p.parrafo + 1))}</span></div>
            ${p.enunciado ? `<p class="idi-enun">${esc(p.enunciado)}</p>` : ''}<p class="idi-preg-txt" lang="${l}">${esc(p.pregunta)}</p>
            ${campo}
            ${r ? veredictoPregunta(p, r) : p.tipo === 'vf' || p.tipo === 'eleccion' ? '' : `<p class="idi-acciones"><button type="button" class="idi-boton" data-comprobar-preg>${esc(ui('Comprobar'))}</button></p>`}</div>`;
        }).join('')}
        <p class="idi-acciones"><button type="button" class="primario" data-a="siguienteEtapa">${esc(TX.etapas[TX.e + 1] === 'final' ? `${ui('Ver el resultado')} →` : `${ui('Seguir')} →`)}</button></p></section>
      <div><section class="idi-caja"><h3>📖 ${esc(ui('Texto'))} ${TX.modo === 'escucha' && !TX.mostrarTexto ? `<button type="button" class="idi-mini-btn" data-mostrar-texto>${esc(ui('Mostrar'))}</button>` : ''}</h3>
        ${TX.modo === 'escucha' && !TX.mostrarTexto ? `<p class="tenue idi-mini">${esc(ui('Oculto: contesta con lo que recuerdes y tus notas. Tras corregir cada pregunta verás la frase del texto que la justifica.'))}</p>`
    : `<div class="idi-lectura compacta" lang="${l}">${parrafosHtml(x, TX.marcar)}</div>`}</section>${notasHtml('')}</div></div>`;
  }
  /** Corrige una pregunta como responder() de idiomasPracticas.js; la respuesta breve, sin modelo local: autoevaluación */
  async function comprobarPregunta(id) {
    if (!TX || TX.resultados[id]) return;
    const resp = TX.respuestas[id] || '';
    if (!String(resp).trim()) return;
    const t = await leerPaquete(TX.texto.lengua, `textos/${TX.texto.id.split('.').slice(2).join('.')}.json`);
    const p = ((t && t.preguntas) || []).find((x) => x.id === id);
    if (!p || !TX) return;
    const base = { correcta: p.respuestas[0], respuestas: p.respuestas, cita: p.cita || '', explicacion: p.explicacion || '', parrafo: p.parrafo };
    let r;
    if (p.tipo === 'abierta') r = { ...base, autoevaluar: true };
    else if (p.tipo === 'vf' || p.tipo === 'eleccion') r = { ...base, ok: p.respuestas.some((x) => M.I.normalizar(x) === M.I.normalizar(resp)) };
    else r = { ...base, ...M.I.corregir({ tipo: 'hueco', respuestas: p.respuestas }, resp) };
    TX.resultados[id] = r;
    conservarScroll(() => ePreguntas(principal.querySelector('.idi-etapa')));
  }
  function veredictoPregunta(p, r) {
    const l = TX.texto.lengua;
    if (r.autoevaluar && !r.autoevaluado) {
      return `<div class="idi-ver"><div class="idi-ver-cab">${esc(ui('Compara con la respuesta modelo'))}</div><p lang="${l}"><b>${esc(r.correcta)}</b></p>
        ${r.cita ? `<p class="idi-cita" lang="${l}">«${esc(r.cita)}» <button type="button" class="idi-enlace" data-ir-par="${r.parrafo}">${esc(ui('ver en el texto'))}</button></p>` : ''}
        <p class="idi-mini tenue">${esc(ui('Valóralo tú: compara con la respuesta modelo.'))}</p><div class="segmentos"><button type="button" data-auto="bien">${esc(ui('Bien'))}</button><button type="button" data-auto="regular">${esc(ui('A medias'))}</button><button type="button" data-auto="mal">${esc(ui('Mal'))}</button></div></div>`;
    }
    const ok = r.ok;
    const correcta = p.tipo === 'vf' ? ui({ V: 'Verdadero', F: 'Falso', ND: 'No se dice' }[r.correcta] || r.correcta) : r.correcta;
    return `<div class="idi-ver ${ok ? 'ok' : r.parcial ? 'parcial' : 'mal'}"><div class="idi-ver-cab">${esc(ok ? `✓ ${ui('Correcto')}` : r.parcial ? `≈ ${ui('A medias')}` : r.casi ? `✗ ${ui('Casi: revisa los acentos')}` : `✗ ${ui('No es correcto')}`)}</div>
      ${!ok || p.tipo === 'abierta' ? `<div><small>${esc(p.tipo === 'abierta' ? ui('Respuesta modelo') : ui('Respuesta correcta'))}</small> <b class="idi-bien" lang="${l}">${esc(correcta)}</b>${r.respuestas && r.respuestas.length > 1 && p.tipo === 'vocabulario' ? ` <span class="tenue">· ${esc(ui('también {0}', r.respuestas.slice(1).join(' · ')))}</span>` : ''}</div>` : ''}
      ${r.cita ? `<p class="idi-cita" lang="${l}">«${esc(r.cita)}» <button type="button" class="idi-enlace" data-ir-par="${r.parrafo}">${esc(ui('ver en el texto'))}</button></p>` : ''}
      ${r.explicacion ? `<p class="tenue">${esc(r.explicacion)}</p>` : ''}</div>`;
  }

  function eFinal(z) {
    const x = TX.texto, l = x.lengua;
    const rs = Object.values(TX.resultados).filter((r) => !r.autoevaluar || r.autoevaluado);
    const bien = rs.filter((r) => r.ok).length + 0.5 * rs.filter((r) => r.parcial).length;
    if (!TX.guardado) {
      TX.guardado = true;
      const segundos = (Date.now() - TX.t0) / 1000;
      const prev = textosHechos()[x.id];
      const reg = prev ? JSON.parse(JSON.stringify(prev)) : { lengua: l, campo: x.campo, veces: 0, modos: {}, comprension: [], dictado: [], resumen: [] };
      reg.veces += 1; reg.ultima = new Date().toISOString(); reg.modos[TX.modo] = (reg.modos[TX.modo] || 0) + 1;
      if (rs.length) reg.comprension = [...(reg.comprension || []), Math.round((bien / rs.length) * 100) / 100].slice(-10);
      PR.textos[x.id] = reg;
      PR.sesiones.push({ id: `t${Date.now()}`, fecha: new Date(Date.now() - segundos * 1000).toISOString(), lengua: l, tipo: TX.modo === 'escucha' ? 'escucha' : 'lectura',
        minutos: Math.round(segundos / 6) / 10, materias: [], texto: x.id, ejercicios: rs.length, aciertos: bien, prueba: true });
      // el marco se pintó antes de que hubiera cambios de prueba: el aviso, ahora
      const barra = principal.querySelector('.idi-v-texto > .idi-barra');
      if (barra && !principal.querySelector('.idi-prueba')) barra.insertAdjacentHTML('afterend', bandaPrueba());
    }
    const glosa = (g) => (enL() ? `${g.definicion_l ? esc(g.definicion_l) : ''}${g.significado ? ` <span class="idi-es">${esc(g.significado)}</span>` : ''}` : esc(g.significado));
    z.innerHTML = `<div class="idi-p-final">
      <section class="idi-caja"><h3>${esc(ui('Resultado'))}</h3><div class="idi-res-cifras">
        ${TX.resumen.trim() ? `<div><b>${palabras(TX.resumen)}</b><small>${esc(ui('Resumen'))}</small></div>` : ''}
        ${rs.length ? `<div><b>${Math.round((100 * bien) / rs.length)} %</b><small>${esc(ui('Preguntas ({0} de {1})', bien, rs.length))}</small></div>` : ''}
        <div><b>${reloj((Date.now() - TX.t0) / 1000)}</b><small>${esc(ui('Tiempo'))}</small></div></div>
        <p class="tenue idi-mini">${esc(ui('Sesión terminada (de prueba): no se guarda.'))}</p></section>
      ${TX.resumen.trim() ? `<section class="idi-caja"><h3>✍️ ${esc(ui('Tu resumen'))}</h3><p class="idi-mi-resumen" lang="${l}">${esc(TX.resumen)}</p>
        ${x.resumenModelo ? `<details><summary>${esc(ui('Resumen modelo'))}</summary><p lang="${l}">${esc(x.resumenModelo)}</p></details>` : ''}</section>` : ''}
      <section class="idi-caja"><h3>📖 ${esc(TX.modo === 'escucha' ? ui('El texto que escuchaste') : ui('El texto'))}</h3><details ${TX.modo === 'escucha' ? 'open' : ''}><summary>${esc(ui('Ver el texto'))}</summary>
        <div class="idi-lectura compacta" lang="${l}">${parrafosHtml(x)}</div></details></section>
      ${x.glosario.length ? `<section class="idi-caja"><h3>📚 ${esc(ui('Vocabulario del texto'))}</h3><div class="idi-glos">${x.glosario.map((g) => `<span><b lang="${l}">${esc(g.palabra)}</b> ${glosa(g)}${g.nota ? ` <i class="tenue">${esc(g.nota)}</i>` : ''}</span>`).join('')}</div></section>` : ''}
      ${x.tribunal.length ? `<section class="idi-caja"><h3>🗣️ ${esc(ui('Para practicar el oral'))}</h3><p class="idi-ayuda">${esc(ui('Exponlo en voz alta o responde a las preguntas que haría el tribunal sobre este texto.'))}</p>
        <ul class="idi-trib">${x.tribunal.slice(0, 4).map((q) => `<li lang="${l}">${esc(q.pregunta)} <span class="tenue idi-mini">${esc(q.pista_es || '')}</span></li>`).join('')}</ul></section>` : ''}
      <p class="idi-acciones centro"><a class="idi-boton primario" href="${dir({ vista: 'biblioteca' })}">${esc(ui('Volver a la biblioteca'))}</a></p></div>`;
  }

  // ---------------------------------------------------------------- voz del sistema (speechSynthesis): ejemplos, frases y textos
  const vozDisponible = () => !!(window.speechSynthesis && window.SpeechSynthesisUtterance);
  function vozPara(l) {
    const vs = window.speechSynthesis.getVoices().filter((v) => v.lang && v.lang.replace('_', '-').toLowerCase().startsWith(l));
    const pref = vs.filter((v) => v.lang.replace('_', '-') === VOZ[l]);
    const buena = (xs) => xs.find((v) => /premium|enhanced|mejorada|améliorée/i.test(v.name)) || xs[0];
    return buena(pref) || buena(vs) || null;
  }
  function decir(texto, l, velocidad = 0.92, alAcabar) {
    if (!vozDisponible()) return;
    window.speechSynthesis.cancel();
    const u = new SpeechSynthesisUtterance(texto);
    u.lang = VOZ[l] || l;
    u.rate = velocidad;
    const v = vozPara(l); if (v) u.voice = v;
    if (alAcabar) { u.onend = alAcabar; u.onerror = alAcabar; }
    window.speechSynthesis.speak(u);
  }
  /** Lector de un texto por frases: play, pausa (vuelve a empezar la frase), frase anterior, velocidad */
  const LECTOR = {
    de: null, frases: null, i: 0, activo: false, velocidad: Number(guardado().leer('idiomasVelocidadVoz', 0.95)) || 0.95, turno: 0,
    cargar(x) {
      this.parar();
      this.de = x;
      this.frases = [];
      x.parrafos.forEach((p, k) => { for (const f of String(p).match(/[^.!?…]+(?:[.!?…]+["»”’)\]]*|$)\s*/g) || []) if (f.trim()) this.frases.push({ p: k, t: f.trim() }); });
      this.i = 0;
    },
    play() {
      if (!this.frases || !this.frases.length) return;
      if (this.i >= this.frases.length) this.i = 0;
      this.activo = true;
      const turno = ++this.turno;
      const siguiente = () => {
        if (!this.activo || turno !== this.turno) return;
        this.i += 1;
        if (this.i >= this.frases.length) { this.activo = false; this.pintar(true); return; }
        this.pintar();
        decir(this.frases[this.i].t, this.de.lengua, this.velocidad, siguiente);
      };
      this.pintar();
      decir(this.frases[this.i].t, this.de.lengua, this.velocidad, siguiente);
    },
    pausa() { this.activo = false; this.turno += 1; if (vozDisponible()) window.speechSynthesis.cancel(); this.pintar(); },
    parar() { this.activo = false; this.turno += 1; if (vozDisponible()) window.speechSynthesis.cancel(); },
    atras() { const a = this.activo; this.pausa(); this.i = Math.max(0, this.i - 1); if (a) this.play(); else this.pintar(); },
    pintar(fin) {
      if (!principal) return;
      const b = principal.querySelector('[data-voz-play]'), leer = principal.querySelector('[data-voz-leer]');
      const texto = this.activo ? `⏸ ${ui('Pausa')}` : fin ? `↺ ${ui('Otra vez')}` : this.i ? `▶ ${ui('Seguir')}` : null;
      if (b) b.textContent = texto || `▶ ${ui('Escuchar')}`;
      if (leer) leer.textContent = texto || `🔊 ${ui('Escucharlo')}`;
      const barra = principal.querySelector('.idi-escucha-barra i');
      if (barra && this.frases) barra.style.width = `${(100 * Math.min(this.i + (this.activo ? 0.5 : 0), this.frases.length)) / (this.frases.length || 1)}%`;
      const pos = principal.querySelector('.idi-escucha-pos');
      if (pos && this.frases) pos.textContent = ui('Frase {0} de {1}', Math.min(this.i + 1, this.frases.length), this.frases.length);
      const f = this.frases && this.frases[this.i];
      principal.querySelectorAll('.idi-par').forEach((p) => p.classList.toggle('sonando', this.activo && f && Number(p.dataset.par) === f.p));
    },
  };
  function pararVoz() { LECTOR.parar(); }

  // ---------------------------------------------------------------- acciones
  function deshacerPrueba() {
    const cambiaUI = !!(PR.perfil && ((PR.perfil.ajustes || {}).idiomaFichas === 'es') !== (((B.perfil || {}).ajustes || {}).idiomaFichas === 'es'));
    PR.perfil = null; PR.regs = {}; PR.errores = null; PR.sesiones = []; PR.textos = {}; PR.clases.clear(); PR.clasesFuera.clear();
    PR.anotaciones = null; PR.miDicc = null; PR.verbos = {}; PR.escritos.clear();
    for (const x of EXT || []) if (x.deshacer) x.deshacer();
    if (K.clase) { const id = K.clase.id; K.clase = null; if (vista === 'clase') { abrirClase(id); return; } }
    if (BIB) { const h = textosHechos(); BIB.textos = BIB.textos.map((t) => ({ ...t, hecho: h[t.id] || null })); }
    if (cambiaUI) { cambiarModoUI(); return; }
    refrescar();
  }
  /** Otro perfil (Ajustes › Idiomas): se lee de nuevo y los cambios de prueba del anterior se olvidan. Si Idiomas está a la vista, al inicio */
  async function cambiarPerfil(dirPerfil) {
    if (esPerfilPrueba(dirPerfil)) PERFILES.activo = dirPerfil;
    else { PERFILES.activo = null; guardado().poner('idiomasPerfil', dirPerfil); }
    await recargarPerfil();
  }
  /**
   * Nuevo perfil, de prueba (como crearPerfil de idiomasPanel.js, en memoria): {nombre, segundo, niveles, compromisos}. Pasa a ser el
   * elegido. → {ok, dir, nombre} o {ok: false, error}
   */
  async function crearPerfilPrueba(p) {
    const nombre = String(p.nombre || '').trim();
    if (!nombre) return { ok: false, error: 'Escribe un nombre para el perfil.' };
    const I = M && M.I;
    const slug = I && I.slug ? I.slug(nombre) : nombre.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '') || 'usuario';
    const dirNuevo = `idiomas-${slug}`;
    if ((B ? B.perfiles : []).some((x) => x.dir === dirNuevo) || PERFILES.fuera.has(dirNuevo) || esPerfilPrueba(dirNuevo)) return { ok: false, error: `Ya existe un perfil «${nombre}».` };
    const segundo = p.segundo || 'fr';
    const niveles = p.niveles || {};
    const perfilNuevo = { nombre, creado: new Date().toISOString(), segundo, idiomas: { en: { nivel: niveles.en || 'B1' }, [segundo]: { nivel: niveles[segundo] || 'B1' } },
      compromisos: p.compromisos || [], medios: [], ajustes: { ejercicios: 10 }, avisos: {} };
    PERFILES.prueba.push({ dir: dirNuevo, nombre, perfil: perfilNuevo });
    await cambiarPerfil(dirNuevo);
    return { ok: true, dir: dirNuevo, nombre };
  }
  /** Eliminar un perfil, de prueba: el creado aquí desaparece; el de la carpeta se quita de la lista (la carpeta no se toca). → lo que hace falta para deshacerlo */
  async function eliminarPerfilPrueba(dirPerfil) {
    const i = PERFILES.prueba.findIndex((p) => p.dir === dirPerfil);
    const quitado = i >= 0 ? PERFILES.prueba.splice(i, 1)[0] : null;
    if (!quitado) PERFILES.fuera.add(dirPerfil);
    if (PERFILES.activo === dirPerfil) PERFILES.activo = null;
    await recargarPerfil();
    return { dir: dirPerfil, quitado };
  }
  async function restaurarPerfil({ dir: d, quitado }) {
    if (quitado) PERFILES.prueba.push(quitado); else PERFILES.fuera.delete(d);
    await cambiarPerfil(d);
  }
  /** Vuelve a leer el perfil elegido (tras cambiar, crear o eliminar uno): los cambios de prueba del anterior se olvidan */
  async function recargarPerfil() {
    if (K.grab) { clearInterval(K.grabTic); K.grab = null; }
    PR.perfil = null; PR.regs = {}; PR.errores = null; PR.sesiones = []; PR.textos = {}; PR.clases.clear(); PR.clasesFuera.clear();
    PR.anotaciones = null; PR.miDicc = null; PR.verbos = {}; PR.escritos.clear();
    for (const x of EXT || []) if (x.deshacer) x.deshacer();
    // El perfil nuevo se lee antes de soltar el anterior: lo que se esté pintando a medias termina con este, sin pasar por B a null
    const r = await cargarBase().catch((e) => ({ error: 'fallo', mensaje: e.message || String(e) }));
    paquetes.clear(); fichas.clear(); K = { lista: null, clase: null, tx: [], audio: null, wActual: -1, desplazadoA: 0 }; BIB = null;
    olvidarMotor();
    cargando = null;
    B = r.error ? null : r;
    if (B && !lenguas().includes(st.lengua)) st.lengua = 'en';
    if (aLaVista()) ir({});
  }
  /** ¿Está Idiomas en pantalla? (sus ajustes se pueden cambiar desde otra sección) */
  const aLaVista = () => !!(principal && principal.querySelector('.idi') && location.hash.startsWith('#idiomas'));

  /** Ajustes › Idiomas: lee el perfil si aún no se ha abierto Idiomas y le pasa el recuadro a la parte personal (idiomasPersonal.js) */
  async function pintarAjustes(cont) {
    cont.innerHTML = '<p class="aj-nota">Leyendo tus idiomas…</p>';
    const r = await asegurarBase();
    if (!cont.isConnected) return;
    if (r.error === 'perfil' && r.hayPaquete) { partes(); parte('personal').pintarSinPerfilEn(cont); return; }   // crear uno de prueba
    if (r.error) {
      cont.innerHTML = `<p class="aj-aviso">${esc(r.error === 'perfil' ? 'Falta el paquete de idiomas (TCEE/idiomas). Se descarga con «Sincronizar» en VS Code.' : `No he podido leer tus idiomas: ${r.mensaje}`)}</p>`;
      return;
    }
    partes();
    parte('personal').pintarAjustesEn(cont);
  }

  /** Vuelve a pintar la vista actual con los datos de ahora */
  function refrescar() {
    const ext = (EXT || []).find((x) => x.vistas && x.vistas[vista]);
    if (ext) { if (ext.refrescar) ext.refrescar(vista); else ext.vistas[vista](new URLSearchParams(location.hash.split('?')[1] || '')); return; }
    if (vista === 'inicio') pintarInicio();
    else if (vista === 'ficha' && fichaAbierta) pintarFicha();
    else if (vista === 'clases') pintarClases();
    else if (vista === 'clase' && K.clase) pintarClase();
    else if (vista === 'biblioteca') pintarBiblioteca();
    else if (vista === 'fin' && FIN) pintarFin();
    else if (vista === 'texto' && TX) pintarTexto();
    else if (vista === 'sesion' && S) { S.fichaPintada = null; pintarSesion(); }
  }
  /** Cambio de lengua de la interfaz (Ajustes, de prueba): las cachés del paquete dependen del modo */
  async function cambiarModoUI() {
    BIB = null;
    fichaAbierta = fichaAbierta && { ...fichaAbierta, f: await ficha(fichaAbierta.l, fichaAbierta.f.id) || fichaAbierta.f };
    for (const x of EXT || []) if (x.cambioModo) x.cambioModo();
    refrescar();
  }

  let conectado = null;
  function conectar() {
    if (conectado === principal) return;
    conectado = principal;
    principal.addEventListener('click', (ev) => {
      if (!principal.querySelector('.idi')) return;
      const t = ev.target;
      for (const x of EXT || []) if (x.clic && x.clic(ev, t)) return;
      const es = t.closest('[data-es-ver]');
      if (es) {
        ev.preventDefault();
        let x = es.nextElementSibling;
        for (let p = es.parentElement, i = 0; (!x || !x.classList.contains('idi-es-oculta')) && p && i < 3; p = p.parentElement, i += 1) x = p.querySelector('.idi-es-oculta');
        if (x && x.classList.contains('idi-es-oculta')) x.classList.toggle('vista');
        return;
      }
      const vs = t.closest('[data-vs]');
      if (vs) { enVSCode(ui(vs.dataset.vs)); return; }
      const dz = t.closest('[data-decir]');
      if (dz) { decir(dz.dataset.decir, (S && S.lengua) || (fichaAbierta && fichaAbierta.l) || lengua()); return; }
      const a = t.closest('[data-a]');
      if (a && !a.disabled) { accion(a.dataset.a, a); return; }
      const lg = t.closest('[data-lengua]');
      if (lg) { if (lg.dataset.lengua !== lengua()) { st.lengua = lg.dataset.lengua; recordar(); ir({}); } return; }
      const bq = t.closest('[data-bloque]');
      if (bq) { st.bloque = bq.dataset.bloque; recordar(); conservarScroll(() => pintarInicio()); return; }
      const nv = t.closest('[data-nivel]');
      if (nv) { st.nivelVista = { ...st.nivelVista, [lengua()]: nv.dataset.nivel }; recordar(); pintarInicio(); return; }
      const nn = t.closest('[data-nivel-nuevo]');
      if (nn) {
        const P = perfil();
        PR.perfil = { ...P, idiomas: { ...P.idiomas, [lengua()]: { ...(P.idiomas[lengua()] || {}), nivel: nn.dataset.nivelNuevo } } };
        avisar(ui('Tu nivel cambiado a {0} (de prueba).', nn.dataset.nivelNuevo));
        pintarInicio();
        return;
      }
      const se = t.closest('[data-sesion]');
      if (se && !se.disabled) {
        const k = se.dataset.sesion;
        if (k === 'lectura' || k === 'escucha') { st.modo = k; recordar(); ir({ vista: 'biblioteca', modo: k }); } else if (VISTA_SESION[k]) ir({ vista: VISTA_SESION[k] }); else empezar(k);
        return;
      }
      const er = t.closest('[data-errores]');
      if (er) { ev.preventDefault(); empezar('errores', er.dataset.errores || undefined); return; }
      const dc = t.closest('[data-descartar]');
      if (dc) {
        const [m, ej] = dc.dataset.descartar.split('|');
        PR.errores = errores().map((e) => (e.materia === m && e.ejercicio === ej && !e.resuelto ? { ...e, resuelto: new Date().toISOString() } : e));
        avisar(ui('Error quitado del cuaderno (de prueba).'));
        conservarScroll(() => pintarInicio());
        return;
      }
      const iv = t.closest('[data-ir-vista]');
      if (iv) { ir({ vista: iv.dataset.irVista, modo: iv.dataset.irVista === 'biblioteca' ? st.modo : null }); return; }
      const pr = t.closest('[data-practicar]');
      if (pr) { empezar('ficha', pr.dataset.practicar); return; }
      const md = t.closest('[data-modo]');
      if (md) { st.modo = md.dataset.modo; recordar(); ir({ vista: 'biblioteca', modo: st.modo }); return; }
      const tx = t.closest('[data-texto]');
      if (tx) { prepararTexto(tx.dataset.texto); return; }
      // texto en curso
      const rp = t.closest('[data-resp]');
      if (rp && TX && !rp.disabled) { const p = rp.closest('[data-preg]'); TX.respuestas[p.dataset.preg] = rp.dataset.resp; comprobarPregunta(p.dataset.preg); return; }
      const cp = t.closest('[data-comprobar-preg]');
      if (cp && TX) { comprobarPregunta(cp.closest('[data-preg]').dataset.preg); return; }
      const au = t.closest('[data-auto]');
      if (au && TX) { const id = au.closest('[data-preg]').dataset.preg; TX.resultados[id] = { ...TX.resultados[id], ok: au.dataset.auto === 'bien', parcial: au.dataset.auto === 'regular', autoevaluado: true }; conservarScroll(() => ePreguntas(principal.querySelector('.idi-etapa'))); return; }
      const ip = t.closest('[data-ir-par]');
      if (ip && TX) { TX.marcar = Number(ip.dataset.irPar); TX.mostrarTexto = true; ePreguntas(principal.querySelector('.idi-etapa')); const p = principal.querySelector(`[data-par="${TX.marcar}"]`); if (p) p.scrollIntoView({ block: 'center' }); return; }
      const mt = t.closest('[data-mostrar-texto]');
      if (mt && TX) { TX.mostrarTexto = true; conservarScroll(() => ePreguntas(principal.querySelector('.idi-etapa'))); return; }
      const vt = t.closest('[data-ver-texto]');
      if (vt && TX) { TX.verTexto = !TX.verTexto; const z = principal.querySelector('.idi-etapa'); conservarScroll(() => (etapa() === 'resumen' ? eResumen(z) : eEscuchar(z))); return; }
      const vp = t.closest('[data-voz-play], [data-voz-leer]');
      if (vp && TX) { if (!LECTOR.frases || LECTOR.de !== TX.texto) LECTOR.cargar(TX.texto); if (LECTOR.activo) LECTOR.pausa(); else LECTOR.play(); return; }
      if (t.closest('[data-voz-atras]') && TX) { LECTOR.atras(); return; }
      // clase
      const kr = t.closest('[data-k-r]');
      if (kr) { if (kr.dataset.kR === 'play') { if (AUDK.paused) AUDK.play().catch(() => {}); else AUDK.pause(); } else irAudio((AUDK.currentTime || 0) + Number(kr.dataset.kR), false); return; }
      const kv = t.closest('[data-k-vel]');
      if (kv) { AUDK.playbackRate = Number(kv.dataset.kVel); guardado().poner('idiomasVelocidad', AUDK.playbackRate); principal.querySelectorAll('[data-k-vel]').forEach((x) => x.setAttribute('aria-pressed', String(x === kv))); return; }
      const kt = t.closest('[data-kt]');
      if (kt) { irAudio(Number(kt.dataset.kt), true); return; }
      const w = t.closest('.idi-k-texto .w');
      if (w && K.tx[0]) { const x = K.tx[0].W[Number(w.dataset.k)]; if (x) irAudio(x.t, true); return; }
      const adj = t.closest('[data-adj]');
      if (adj) { verAdjunto(adj.dataset.adj); return; }
      const ktr = t.closest('[data-k-transcribir]');
      if (ktr) { transcribirClase(ktr.dataset.kTranscribir); return; }
      const kvz = t.closest('[data-k-voces]');
      if (kvz && !kvz.disabled) { vocesClase(kvz.dataset.kVoces); return; }
      const kqa = t.closest('[data-k-quitar-aud]');
      if (kqa) { quitarAudioClase(kqa.dataset.kQuitarAud); return; }
      const kco = t.closest('[data-k-cola]');
      if (kco && K.clase && window.Trabajos) { window.Trabajos.quitar(idTx(K.clase, { fichero: kco.dataset.kCola })); avisar(ui('Fuera de la cola: queda pendiente.')); }
    });
    principal.addEventListener('change', (ev) => {
      if (!principal.querySelector('.idi')) return;
      const t = ev.target;
      for (const x of EXT || []) if (x.cambio && x.cambio(ev, t)) return;
      if (t.matches('[data-f]')) { st.bib = { ...st.bib, [t.dataset.f]: t.value }; recordar(); pintarListaBib(); return; }
      if (t.matches('[data-k-subir]')) { subirAudios(t); return; }
      if (t.matches('[data-k-adjuntar]')) { adjuntarFicheros(t); return; }
      if (t.matches('[data-k-nvoces]')) { guardado().poner('canteNVoces', Number(t.value) || 0); return; }
      if (t.matches('[data-vel]')) { LECTOR.velocidad = Number(t.value) || 1; guardado().poner('idiomasVelocidadVoz', LECTOR.velocidad); if (LECTOR.activo) { LECTOR.pausa(); LECTOR.play(); } }
    });
    principal.addEventListener('input', (ev) => {
      if (!principal.querySelector('.idi')) return;
      const t = ev.target;
      for (const x of EXT || []) if (x.entrada && x.entrada(ev, t)) return;
      if (t.matches('.idi-tx-notas') && TX) TX.notas = t.value;
      else if (t.matches('.idi-resumen') && TX) contarResumen();
      else if (t.matches('[data-escribe]') && TX) TX.respuestas[t.closest('[data-preg]').dataset.preg] = t.value;
      else if (t.matches('.idi-k-notas') && K.clase && !K.clase.guardada) { cambiarClase({ notas: t.value }); const bp = principal.querySelector('.idi-prueba'); if (!bp) { const y = principal.scrollTop; pintarClase(); principal.scrollTop = y; const n = principal.querySelector('.idi-k-notas'); if (n) { n.focus(); n.setSelectionRange(n.value.length, n.value.length); } } }
    });
    principal.addEventListener('keydown', (ev) => {
      if (!principal.querySelector('.idi')) return;
      const t = ev.target;
      for (const x of EXT || []) if (x.teclaCampo && x.teclaCampo(ev, t)) return;
      // Intro corrige; el mismo Intro no debe llegar a las teclas generales (pasaría ya al siguiente ejercicio)
      if (ev.key === 'Enter' && t.matches('.idi-resp')) { ev.preventDefault(); ev.stopPropagation(); comprobar(false); return; }
      if (ev.key === 'Enter' && t.matches('input[data-escribe]') && TX) { ev.preventDefault(); ev.stopPropagation(); comprobarPregunta(t.closest('[data-preg]').dataset.preg); }
    });
    // la línea del tiempo de la clase: pulsar lleva a ese punto y, sin soltar, se arrastra; al pasar, el instante
    principal.addEventListener('mousedown', (ev) => {
      if (ev.button !== 0 || vista !== 'clase' || !principal.querySelector('.idi')) return;
      const linea = ev.target.closest && ev.target.closest('.idi-k-linea');
      if (!linea || !K.audio) return;
      ev.preventDefault();
      const ir2 = (e2) => { const l2 = principal.querySelector('.idi-k-linea') || linea; const r = l2.getBoundingClientRect(); if (r.width) irAudio(Math.max(0, Math.min(1, (e2.clientX - r.left) / r.width)) * (K.audio.segundos || AUDK.duration || 0), false); };
      ir2(ev);
      const soltar = () => { document.removeEventListener('mousemove', ir2); document.removeEventListener('mouseup', soltar); };
      document.addEventListener('mousemove', ir2);
      document.addEventListener('mouseup', soltar);
    });
    principal.addEventListener('mousemove', (ev) => {
      if (vista !== 'clase' || !principal.querySelector('.idi')) return;
      const globo = principal.querySelector('.idi-k-linea .cante-globo');
      if (!globo) return;
      const linea = ev.target.closest && ev.target.closest('.idi-k-linea');
      if (!linea || !K.audio) { globo.hidden = true; return; }
      const r = linea.getBoundingClientRect(), x = Math.max(0, Math.min(1, (ev.clientX - r.left) / r.width));
      globo.textContent = reloj(x * (K.audio.segundos || AUDK.duration || 0));
      globo.style.left = `${x * 100}%`;
      globo.hidden = false;
    });
    principal.addEventListener('wheel', () => { K.desplazadoA = Date.now(); }, { passive: true });
  }

  function accion(a) {
    if (a === 'deshacerPrueba') { deshacerPrueba(); return; }
    if (a === 'perfilNuevo' || a === 'perfilAjustes') { if (window.Ajustes) window.Ajustes.abrir('idiomas'); return; }   // crear o quitar perfiles: Ajustes › Idiomas
    if (a === 'plegar') { st.plegada = !st.plegada; recordar(); if (S) { S.fichaPintada = null; pintarSesion(); } return; }
    if (a === 'comprobar') { comprobar(false); return; }
    if (a === 'nose') { comprobar(true); return; }
    if (a === 'siguiente') { siguiente(); return; }
    if (a === 'terminar') { terminar(); return; }
    if (a === 'siguienteEtapa') { if (TX) siguienteEtapa(); return; }
    if (a === 'corregirResumen') { corregirResumen(); return; }
    if (a === 'compararResumen') { if (TX) { const ta = principal.querySelector('.idi-resumen'); if (ta) TX.resumen = ta.value; TX.comparar = true; conservarScroll(() => eResumen(principal.querySelector('.idi-etapa'))); } return; }
    if (a === 'salirTexto') { pararVoz(); TX = null; ir({ vista: 'biblioteca' }); return; }
    if (a === 'claseGuardar') { cambiarClase({ guardada: new Date().toISOString() }); AUDK.pause(); K.verAudio = false; avisar(ui('Clase guardada (de prueba).')); pintarClase(); return; }
    if (a === 'claseEditar') { cambiarClase({ guardada: undefined }); pintarClase(); return; }
    if (a === 'claseAudio') { K.verAudio = !K.verAudio; if (!K.verAudio) AUDK.pause(); pintarClase(); return; }
    // clases de prueba
    if (a === 'claseNueva') { nuevaClase(); return; }
    if (a === 'claseEliminar') { eliminarClase(); return; }
    if (a === 'claseGrabar') { empezarGrabClase(); return; }
    if (a === 'claseParar') { pararGrabClase(false); return; }
    if (a === 'claseDescartarGrab') { pararGrabClase(true); return; }
    if (a === 'claseCancelar') { if (window.Trabajos) window.Trabajos.cancelar(); return; }
    if (a === 'claseSubir' || a === 'claseAdjuntar') { const i = principal.querySelector(a === 'claseSubir' ? '[data-k-subir]' : '[data-k-adjuntar]'); if (i) { i.value = ''; i.click(); } }
  }

  /** Avisos de trabajos.js (transcribir e identificar voces, de prueba): la clase a la vista sigue su avance */
  if (window.Trabajos) window.Trabajos.escuchar((ev) => {
    if (!principal || vista !== 'clase' || !K.clase || !principal.querySelector('.idi-k-gestion')) return;
    if (ev.tipo === 'estado') { repintarGestion(); return; }
    const T = window.Trabajos;
    for (const el of principal.querySelectorAll('.idi-k-gestion [data-trabajo-pct]')) { const tr = T.de(el.dataset.trabajoPct); if (tr) el.textContent = `${tr.pct} %`; }
    for (const el of principal.querySelectorAll('.idi-k-gestion [data-trabajo-barra]')) { const tr = T.de(el.dataset.trabajoBarra); if (tr) el.style.width = `${tr.pct}%`; }
  });

  /** Teclas (las llama app.js): Esc vuelve atrás; en Inicio, ← → cambian de nivel; en una clase, espacio y ← → para el audio */
  function tecla(ev) {
    if (!principal || !principal.querySelector('.idi')) return false;
    const enCampo = /^(INPUT|SELECT|TEXTAREA)$/.test((document.activeElement || {}).tagName || '');
    if (ev.metaKey || ev.ctrlKey || ev.altKey) return false;
    if (ev.key === 'Escape') {
      if (document.querySelector('.idi-dlg-fondo')) return false;
      for (const x of EXT || []) if (x.escape && x.escape(ev)) return true;
      const ext = (EXT || []).find((x) => x.vistas && x.vistas[vista]);
      if (ext) { const q = ext.atras ? ext.atras(vista) : {}; if (q) { ir(q); return true; } return false; }
      if (vista === 'ficha' || vista === 'clases' || vista === 'biblioteca' || vista === 'fin') { ir({}); return true; }
      if (vista === 'clase') { ir({ vista: 'clases' }); return true; }
      return false;
    }
    for (const x of EXT || []) if (x.tecla && x.tecla(ev, enCampo)) return true;
    if (enCampo) return false;
    if (vista === 'inicio' && (ev.key === 'ArrowLeft' || ev.key === 'ArrowRight')) {
      const i = NIVELES.indexOf(nivelVista(lengua())) + (ev.key === 'ArrowLeft' ? -1 : 1);
      if (i >= 0 && i < NIVELES.length) { st.nivelVista = { ...st.nivelVista, [lengua()]: NIVELES[i] }; recordar(); pintarInicio(); }
      return true;
    }
    if (vista === 'clase' && K.audio && K.audio.estado === 'listo') {
      if (ev.key === ' ') { if (AUDK.paused) AUDK.play().catch(() => {}); else AUDK.pause(); return true; }
      if (ev.key === 'ArrowLeft' || ev.key === 'ArrowRight') { irAudio((AUDK.currentTime || 0) + (ev.key === 'ArrowLeft' ? -5 : 5) * (ev.shiftKey ? 2 : 1), false); return true; }
    }
    // Intro pasa al siguiente ejercicio (si el foco está en un botón, ya lo hace el propio botón)
    if (vista === 'sesion' && ev.key === 'Enter' && (document.activeElement || {}).tagName !== 'BUTTON' && principal.querySelector('[data-a="siguiente"]')) { siguiente(); return true; }
    return false;
  }

  // Al salir de la sección se para lo que suene
  window.addEventListener('hashchange', () => { if (!location.hash.startsWith('#idiomas')) { AUDK.pause(); pararVoz(); clearInterval(tic); } });

  window.Ajustes.registrar('idiomas', { titulo: 'Idiomas', orden: 4, pintar: (cont) => {
    pintarAjustes(cont).catch((e) => { cont.innerHTML = `<p class="aj-aviso">No he podido leer tus idiomas: ${esc(e.message || e)}</p>`; });
  } });

  return { mostrar, tecla };
})();
