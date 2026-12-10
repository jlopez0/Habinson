import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_icons.dart';
import '../../../app/mascot.dart';
import '../../../app/theme.dart';
import '../../../core/consequences/consequence_banner.dart';
import '../../../core/consequences/consequences.dart';
import '../../../core/consequences/retos_filter.dart';
import '../../../core/content/prompts.dart';
import '../../../core/mesa/protocol.dart' show Asiento;
import '../../../core/mesa/mesa_texts.dart';
import '../../../core/mesa/ui/hidden_answer.dart';
import '../../../core/mesa/ui/seat_status.dart';
import '../../../core/mesa/ui/secret_vote.dart';
import '../../../core/settings/app_feedback.dart';
import '../../infiltrado/ui/infiltrado_widgets.dart' show SlabText;
import '../../prompt_deck/game_colors.dart';
import '../cifras_data.dart';
import '../cifras_logic.dart';
import '../cifras_texts.dart';
import '../domain/cifras_scoring.dart';
import '../domain/cifras_table.dart';
import '../ui/cifras_number_input.dart';
import '../ui/cifras_widgets.dart';
import 'cifras_mesa_texts.dart';

/// Lo que necesita una página de asiento: la vista de este móvil, los asientos de
/// la mesa (nombres y colores), el modo y cómo enviar una acción.
class CifrasSeatDatos {
  const CifrasSeatDatos({
    required this.v,
    required this.asientos,
    required this.modo,
    required this.enviar,
    this.alVolverASala,
  });

  final CifrasView v;
  final List<Asiento> asientos;

  /// `puntos` o `retos`; nunca Sorbos en la Mesa (D31).
  final ConsequenceMode modo;
  final void Function(CifrasAccion accion) enviar;

  /// Solo en el móvil de quien abre la mesa: vuelve a la sala al acabar.
  final VoidCallback? alVolverASala;

  String nombre(String id) {
    for (final a in asientos) {
      if (a.id == id) return a.nombre;
    }
    return '?';
  }

  int color(String id) {
    for (final a in asientos) {
      if (a.id == id) return a.color;
    }
    return 0xFF90A4AE;
  }

  /// Este asiento sigue en la partida (no se le ha dicho "Seguir sin").
  bool get activo => v.jugadores.any((j) => j.id == v.yo && j.activo);

  Set<String> get activos => {
    for (final j in v.jugadores)
      if (j.activo) j.id,
  };

  /// Quien tiene que actuar en la fase de respuestas: todos menos el Sabio en M3.
  Set<String> get esperados =>
      v.mecanica == CifrasMecanica.farol ? activos.difference({?v.sabio}) : activos;

  String cifra(double x, {bool abreviar = true}) => CifrasTexts.cifraConUnidad(
    x,
    unidad: v.carta.unidad,
    decimales: v.carta.decimales,
    escala: v.carta.escala,
    abreviar: abreviar,
  );
}

/// Cuerpo desplazable con un pie fijo (el botón de la fase).
class _Pagina extends StatelessWidget {
  const _Pagina({required this.children, this.footer});

  final List<Widget> children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 4, bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
      if (footer != null) ...[const SizedBox(height: 8), footer!],
    ],
  );
}

/// La página que toca según la fase de la vista de este asiento.
class CifrasSeatPagina extends StatelessWidget {
  const CifrasSeatPagina({super.key, required this.datos});

  final CifrasSeatDatos datos;

  @override
  Widget build(BuildContext context) {
    final v = datos.v;
    switch (v.fase) {
      case CifrasFase.fin:
        return _Fin(datos);
      case CifrasFase.revelado:
        return _Revelado(datos);
      case CifrasFase.eleccion:
        if (!datos.activo) return _Fuera(datos);
        return v.esSabio ? _SabioElige(datos) : _EsperaSabio(datos);
      case CifrasFase.respuestas:
        if (!datos.activo) return _Fuera(datos);
        return switch (v.mecanica) {
          CifrasMecanica.aOjo => _AOjo(datos),
          CifrasMecanica.masMenos => _MasMenos(datos),
          CifrasMecanica.farol => v.esSabio ? _SabioEspera(datos) : _VotoFarol(datos),
        };
    }
  }
}

// ---------------------------------------------------------------------------
// Piezas comunes
// ---------------------------------------------------------------------------

CifraCarta _carta(CifraCartaView c) =>
    CifraCarta(
      categoria: c.categoria,
      pregunta: c.pregunta,
      fechaDato: c.fechaDato,
      estable: c.estable,
    );

/// Dos botones grandes, uno encima del otro (caben con letra grande).
class _Opciones extends StatelessWidget {
  const _Opciones({required this.opciones});

  final List<(String texto, VoidCallback onTap)> opciones;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, o) in opciones.indexed) ...[
        if (i > 0) const SizedBox(height: 12),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
          onPressed: o.$2,
          child: Text(o.$1, textAlign: TextAlign.center),
        ),
      ],
    ],
  );
}

/// Quién falta por actuar y, a quien abre la mesa, "Seguir sin X".
class _Estado extends StatelessWidget {
  const _Estado(this.d, {required this.esperados, this.esVoto = false});

  final CifrasSeatDatos d;
  final Set<String> esperados;
  final bool esVoto;

  @override
  Widget build(BuildContext context) => MesaSeatStatusMesa(
    yo: d.v.yo,
    respondieron: esperados.difference(d.v.pendientes.toSet()),
    esperados: esperados,
    esVoto: esVoto,
    etiquetaRespondio: esVoto
        ? MesaComponentTexts.yaHaVotado
        : MesaComponentTexts.yaRespondio,
    faseKey: '${d.v.ronda}-${d.v.fase.name}',
  );
}

/// El botón "Revelar" cuando todos han respondido (lo ve cualquier asiento activo).
Widget? _pieRevelar(CifrasSeatDatos d) {
  if (!d.v.puedeRevelar) return null;
  return FilledButton(
    onPressed: () {
      AppFeedback.medium();
      d.enviar(const CifrasRevelar());
    },
    child: const Text(CifrasTexts.revelar, textAlign: TextAlign.center),
  );
}

/// "Todos han respondido" con el aviso de que el valor sale a la vez.
class _TodosListos extends StatelessWidget {
  const _TodosListos();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Center(child: AppIcon.checkCircle.widget(size: 44)),
      const SizedBox(height: 8),
      const SlabText(CifrasTexts.todosHanRespondido, size: 22),
      const SizedBox(height: 6),
      const Text(
        CifrasMesaTexts.revelarAviso,
        textAlign: TextAlign.center,
        style: TextStyle(color: GameColors.mutedText),
      ),
    ],
  );
}

/// Quien se ha quedado fuera con "Seguir sin X".
class _Fuera extends StatelessWidget {
  const _Fuera(this.d);

  final CifrasSeatDatos d;

  @override
  Widget build(BuildContext context) => _Pagina(
    children: [
      _carta(d.v.carta),
      const SizedBox(height: 16),
      const Text(
        CifrasMesaTexts.fueraDeLaPartida,
        textAlign: TextAlign.center,
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ],
  );
}

// ---------------------------------------------------------------------------
// M1 · A ojo
// ---------------------------------------------------------------------------

class _AOjo extends StatelessWidget {
  const _AOjo(this.d);

  final CifrasSeatDatos d;

  @override
  Widget build(BuildContext context) {
    final v = d.v;
    final c = v.carta;
    final mia = v.miRespuesta;
    if (mia == null) {
      return _Pagina(
        children: [
          _carta(c),
          const SizedBox(height: 16),
          CifrasNumberInput(
            // Una entrada nueva por ronda: nadie hereda la cifra anterior.
            key: ValueKey('mesa-${v.ronda}-${v.yo}'),
            decimales: c.decimales,
            unidad: c.unidad,
            anio: CifrasTexts.esAnio(c.escala, c.unidad),
            mostrarEscalas: c.escala == CifraEscala.log,
            permitirCero: c.escala == CifraEscala.lineal,
            onSubmitted: (x) {
              AppFeedback.light();
              d.enviar(CifrasResponder(x));
            },
          ),
        ],
      );
    }
    return _Pagina(
      footer: _pieRevelar(d),
      children: [
        _carta(c),
        const SizedBox(height: 12),
        CifraRecuadro(
          etiqueta: CifrasMesaTexts.tuRespuestaTitulo,
          cifra: d.cifra(mia, abreviar: false),
        ),
        const SizedBox(height: 12),
        if (v.pendientes.isEmpty) ...[const _TodosListos(), const SizedBox(height: 12)],
        _Estado(d, esperados: d.esperados),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// M2 · Más o menos
// ---------------------------------------------------------------------------

class _MasMenos extends StatelessWidget {
  const _MasMenos(this.d);

  final CifrasSeatDatos d;

  @override
  Widget build(BuildContext context) {
    final v = d.v;
    final mio = v.miVotoMasMenos;
    return _Pagina(
      footer: _pieRevelar(d),
      children: [
        _carta(v.carta),
        const SizedBox(height: 12),
        if (v.referencia != null)
          CifraRecuadro(
            etiqueta: CifrasTexts.referenciaTitulo,
            cifra: d.cifra(v.referencia!),
          ),
        const SizedBox(height: 12),
        const Text(
          CifrasTexts.preguntaMasMenos,
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        const SizedBox(height: 12),
        MesaSecretVote(
          key: ValueKey('voto-${v.ronda}'),
          opciones: const [
            MesaOpcionVoto(id: 'mas', etiqueta: CifrasTexts.mas),
            MesaOpcionVoto(id: 'menos', etiqueta: CifrasTexts.menos),
          ],
          votoEnviado: mio?.name,
          onVotar: (id) => d.enviar(
            CifrasVotarMasMenos(id == 'mas' ? MasMenos.mas : MasMenos.menos),
          ),
        ),
        const SizedBox(height: 12),
        if (v.pendientes.isEmpty) ...[const _TodosListos(), const SizedBox(height: 12)],
        _Estado(d, esperados: d.esperados, esVoto: true),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// M3 · El farol
// ---------------------------------------------------------------------------

/// El Sabio ve el valor y elige qué enseña.
class _SabioElige extends StatelessWidget {
  const _SabioElige(this.d);

  final CifrasSeatDatos d;

  @override
  Widget build(BuildContext context) {
    final v = d.v;
    final valor = v.valorSabio;
    final falsa = v.falsaSabio;
    return _Pagina(
      children: [
        const Text(
          CifrasTexts.eresSabio,
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        const SizedBox(height: 12),
        _carta(v.carta),
        const SizedBox(height: 12),
        if (valor != null)
          CifraRecuadro(
            etiqueta: CifrasTexts.valorSoloTu,
            cifra: d.cifra(valor),
            destacado: true,
          ),
        const SizedBox(height: 12),
        const Text(
          CifrasTexts.eligeQueEnsenas,
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        const SizedBox(height: 12),
        if (valor != null && falsa != null)
          _Opciones(
            opciones: [
              (
                CifrasTexts.ensenarVerdad(d.cifra(valor, abreviar: false)),
                () {
                  AppFeedback.light();
                  d.enviar(const CifrasElegirFarol(false));
                },
              ),
              (
                CifrasTexts.marcarFarol(d.cifra(falsa, abreviar: false)),
                () {
                  AppFeedback.light();
                  d.enviar(const CifrasElegirFarol(true));
                },
              ),
            ],
          ),
      ],
    );
  }
}

/// Quien no es el Sabio espera a que elija.
class _EsperaSabio extends StatelessWidget {
  const _EsperaSabio(this.d);

  final CifrasSeatDatos d;

  @override
  Widget build(BuildContext context) {
    final v = d.v;
    final sabio = v.sabio;
    return _Pagina(
      children: [
        _carta(v.carta),
        const SizedBox(height: 16),
        if (sabio != null)
          Text(
            CifrasMesaTexts.sabioEligiendo(d.nombre(sabio)),
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
        const SizedBox(height: 12),
        if (sabio != null) _Estado(d, esperados: {sabio}),
      ],
    );
  }
}

/// Los demás votan si lo que enseña el Sabio es verdad o un farol.
class _VotoFarol extends StatelessWidget {
  const _VotoFarol(this.d);

  final CifrasSeatDatos d;

  @override
  Widget build(BuildContext context) {
    final v = d.v;
    final mostrada = v.cifraMostrada;
    final sabio = v.sabio == null ? '?' : d.nombre(v.sabio!);
    return _Pagina(
      footer: _pieRevelar(d),
      children: [
        _carta(v.carta),
        const SizedBox(height: 12),
        if (mostrada != null)
          CifraRecuadro(
            etiqueta: CifrasTexts.cifraQueEnsena(sabio),
            cifra: d.cifra(mostrada),
            destacado: true,
          ),
        const SizedBox(height: 12),
        const Text(
          CifrasTexts.preguntaFarol,
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        const SizedBox(height: 12),
        MesaSecretVote(
          key: ValueKey('voto-${v.ronda}'),
          opciones: const [
            MesaOpcionVoto(id: 'verdad', etiqueta: CifrasTexts.verdad),
            MesaOpcionVoto(id: 'farol', etiqueta: CifrasTexts.farol),
          ],
          votoEnviado: v.miVotoFarol?.name,
          onVotar: (id) => d.enviar(
            CifrasVotarFarol(id == 'verdad' ? VotoFarol.verdad : VotoFarol.farol),
          ),
        ),
        const SizedBox(height: 12),
        if (v.pendientes.isEmpty) ...[const _TodosListos(), const SizedBox(height: 12)],
        _Estado(d, esperados: d.esperados, esVoto: true),
      ],
    );
  }
}

/// El Sabio, tras elegir, espera los votos.
class _SabioEspera extends StatelessWidget {
  const _SabioEspera(this.d);

  final CifrasSeatDatos d;

  @override
  Widget build(BuildContext context) {
    final v = d.v;
    final valor = v.valorSabio;
    final mostrada = v.cifraMostrada;
    return _Pagina(
      footer: _pieRevelar(d),
      children: [
        _carta(v.carta),
        const SizedBox(height: 12),
        if (valor != null)
          CifraRecuadro(etiqueta: CifrasTexts.valorSoloTu, cifra: d.cifra(valor)),
        const SizedBox(height: 12),
        if (v.esFarol != null)
          Text(
            CifrasMesaTexts.tuEleccion(farol: v.esFarol!),
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
        if (mostrada != null)
          Text(
            CifrasTexts.cifraMostrada(d.cifra(mostrada, abreviar: false)),
            textAlign: TextAlign.center,
            style: const TextStyle(color: GameColors.mutedText),
          ),
        const SizedBox(height: 12),
        if (v.pendientes.isEmpty)
          const _TodosListos()
        else
          const Text(
            CifrasMesaTexts.esperandoVotos,
            textAlign: TextAlign.center,
            style: TextStyle(color: GameColors.mutedText),
          ),
        const SizedBox(height: 12),
        _Estado(d, esperados: d.esperados, esVoto: true),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Revelado
// ---------------------------------------------------------------------------

/// Una carta con el valor real, solo para ordenar M1 por cercanía: el resto de
/// campos no cuenta para la distancia.
CifraItem _itemDeVista(CifrasView v, double valor) {
  final c = v.carta;
  return CifraItem(
    id: c.id,
    categoria: c.categoria,
    pregunta: c.pregunta,
    valor: valor,
    unidad: c.unidad,
    escala: c.escala,
    decimales: c.decimales,
    fechaDato: c.fechaDato,
    estable: c.estable,
    volatil: CifraVolatil.fijo,
    fuente: c.fuente,
    url: '',
    verificado: true,
    verificadoEl: null,
  );
}

class _Revelado extends StatelessWidget {
  const _Revelado(this.d);

  final CifrasSeatDatos d;

  @override
  Widget build(BuildContext context) {
    final v = d.v;
    final rev = v.revelacion;
    if (rev == null) return const SizedBox.shrink();
    final c = v.carta;
    final ultima = v.ronda >= v.rondasTotal;

    MesaRespuestaOculta fila(String id, String valor, {String? nota}) =>
        MesaRespuestaOculta(
          id: id,
          nombre: d.nombre(id),
          color: d.color(id),
          respondio: true,
          valor: valor,
          nota: nota,
          esMio: id == v.yo,
          destacada: (rev.deltas[id] ?? 0) > 0,
        );

    final filas = <MesaRespuestaOculta>[];
    switch (v.mecanica) {
      case CifrasMecanica.aOjo:
        for (final f in ordenarPorCercania(_itemDeVista(v, rev.valorReal), rev.respuestas)) {
          filas.add(
            fila(
              f.id,
              d.cifra(f.respuesta, abreviar: false),
              nota: f.clavado ? CifrasTexts.clavado : null,
            ),
          );
        }
      case CifrasMecanica.masMenos:
        for (final e in rev.votosMasMenos.entries) {
          filas.add(
            fila(
              e.key,
              CifrasTexts.votoMasMenos(e.value),
              nota: (rev.deltas[e.key] ?? 0) > 0 ? CifrasTexts.acerto : CifrasTexts.fallo,
            ),
          );
        }
      case CifrasMecanica.farol:
        for (final e in rev.votosFarol.entries) {
          filas.add(
            fila(
              e.key,
              CifrasTexts.votoFarol(e.value),
              nota: (rev.deltas[e.key] ?? 0) > 0 ? CifrasTexts.acerto : CifrasTexts.fallo,
            ),
          );
        }
    }

    return _Pagina(
      footer: v.puedeContinuar
          ? FilledButton(
              onPressed: () {
                AppFeedback.light();
                d.enviar(const CifrasContinuar());
              },
              child: Text(
                ultima ? CifrasTexts.verResultado : CifrasTexts.siguienteRonda,
                textAlign: TextAlign.center,
              ),
            )
          : null,
      children: [
        _carta(c),
        const SizedBox(height: 12),
        CifraRecuadro(
          etiqueta: CifrasTexts.valorReal,
          cifra: d.cifra(rev.valorReal),
          destacado: true,
          pie: CifrasTexts.fuente(c.fuente),
        ),
        if (v.mecanica == CifrasMecanica.masMenos && v.referencia != null) ...[
          const SizedBox(height: 8),
          Text(
            CifrasTexts.referenciaValor(d.cifra(v.referencia!)),
            textAlign: TextAlign.center,
            style: const TextStyle(color: GameColors.mutedText),
          ),
        ],
        if (v.mecanica == CifrasMecanica.farol && rev.esFarol != null && v.sabio != null) ...[
          const SizedBox(height: 8),
          Text(
            CifrasTexts.sabioEnsenoFarol(d.nombre(v.sabio!), rev.esFarol!),
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          if (v.cifraMostrada != null)
            Text(
              CifrasTexts.cifraMostrada(d.cifra(v.cifraMostrada!, abreviar: false)),
              textAlign: TextAlign.center,
              style: const TextStyle(color: GameColors.mutedText),
            ),
        ],
        MesaHiddenAnswers(respuestas: filas, revelado: true, titulo: ''),
        const SizedBox(height: 8),
        _Consecuencias(d, deltas: rev.deltas),
      ],
    );
  }
}

/// Qué ha pasado en la ronda: quién suma (solo en Fichas, con números) y a quién
/// le toca, con `ConsequenceBanner`. Los retos salen del mismo grupo en todos los
/// móviles (sin los de +18, que dependen del ajuste de cada uno) para que a quien
/// le toca le salga el mismo reto en todas las pantallas.
class _Consecuencias extends ConsumerWidget {
  const _Consecuencias(this.d, {required this.deltas});

  final CifrasSeatDatos d;
  final Map<String, int> deltas;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modo = d.modo;
    final retosPrompts = ref
        .watch(promptsProvider('assets/content/es/retos.json'))
        .asData
        ?.value;
    final retoPools = RetoPools.fromPrompts(retosPrompts, adultConfirmed: false);
    final porNombre = {for (final e in deltas.entries) d.nombre(e.key): e.value};
    final gana = CifrasTexts.gananLinea(modo, porNombre);
    final losses = {
      for (final e in porNombre.entries)
        if (e.value < 0) e.key: -e.value,
    };
    const muted = TextStyle(color: GameColors.mutedText);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (gana.isNotEmpty) Text(gana, style: muted),
        if (losses.isEmpty)
          Text(CifrasTexts.nadiePaga(modo), style: muted)
        else ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 8),
            child: Text(
              CifrasTexts.pagan(modo),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
          ConsequenceBanner(
            losses: losses,
            mode: modo,
            retoPools: retoPools,
            retoOffset: d.v.ronda,
            inCup: false,
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Fin
// ---------------------------------------------------------------------------

class _Fin extends StatelessWidget {
  const _Fin(this.d);

  final CifrasSeatDatos d;

  @override
  Widget build(BuildContext context) {
    final v = d.v;
    final podio = cifrasPodio({for (final j in v.jugadores) j.id: j.total});
    final ganadores = [
      for (final x in podio)
        if (x.puesto == 1) d.nombre(x.id),
    ];
    final fichas = d.modo == ConsequenceMode.puntos;
    final inactivos = {
      for (final j in v.jugadores)
        if (!j.activo) j.id,
    };
    final quienAbre = d.asientos.isEmpty ? '' : d.asientos.first.nombre;

    return _Pagina(
      footer: d.alVolverASala == null
          ? null
          : FilledButton(
              onPressed: d.alVolverASala,
              child: const Text(CifrasMesaTexts.volverALaSala, textAlign: TextAlign.center),
            ),
      children: [
        Center(
          child: ganadores.isEmpty
              ? AppIcon.target.widget(size: 64)
              : const Jockey(pose: JockeyPose.celebra, size: 88),
        ),
        const SizedBox(height: 12),
        const SlabText(CifrasTexts.finDePartida, size: 24),
        if (v.fin == CifrasFin.pocosJugadores) ...[
          const SizedBox(height: 6),
          const Text(
            CifrasTexts.pocosJugadores,
            textAlign: TextAlign.center,
            style: TextStyle(color: GameColors.mutedText, fontSize: 16),
          ),
        ],
        if (ganadores.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            CifrasTexts.mejorOjo(ganadores),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.gold,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
        ],
        const CifrasSeccion(CifrasTexts.clasificacion),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                for (final x in podio)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        MedalIcon(x.puesto, size: 28),
                        const SizedBox(width: 10),
                        MesaAsientoPunto(
                          color: d.color(x.id),
                          apagado: inactivos.contains(x.id),
                        ),
                        const SizedBox(width: 10),
                        // Nombre y fichas en columna: con letra grande no se
                        // estrechan el uno al otro.
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                x.id == v.yo
                                    ? '${d.nombre(x.id)} · ${MesaTexts.tu}'
                                    : d.nombre(x.id),
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                              if (fichas)
                                Text(
                                  CifrasTexts.totalFichas(x.total),
                                  style: const TextStyle(
                                    color: GameColors.mutedText,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              if (inactivos.contains(x.id))
                                const Text(
                                  MesaTexts.sinConexion,
                                  style: TextStyle(color: AppColors.danger, fontSize: 13),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (d.alVolverASala == null)
          Text(
            quienAbre.isEmpty
                ? CifrasMesaTexts.alVolverALaSala
                : MesaTexts.esperandoAQuienAbre(quienAbre),
            textAlign: TextAlign.center,
            style: const TextStyle(color: GameColors.mutedText),
          ),
      ],
    );
  }
}
