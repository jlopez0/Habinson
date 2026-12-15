import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_icons.dart';
import '../../../app/theme.dart';
import '../../../core/audio/app_sound.dart';
import '../../../core/players/player.dart';
import '../../../core/players/player_widgets.dart';
import '../../../core/settings/app_feedback.dart';
import '../../infiltrado/ui/infiltrado_widgets.dart';
import '../../prompt_deck/game_colors.dart';
import '../cifras_data.dart';
import '../cifras_logic.dart';
import '../cifras_store.dart';
import '../cifras_texts.dart';
import '../domain/cifras_scoring.dart';
import '../domain/cifras_table.dart';
import 'cifras_number_input.dart';
import 'cifras_widgets.dart';

/// Una ronda: pasar el móvil, responder, revelar y ver lo que toca. Todo sale
/// del estado de `cifrasPartidaProvider`; al acabar la partida pasa al
/// resultado.
class CifrasPlayScreen extends ConsumerWidget {
  const CifrasPlayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(cifrasPartidaProvider);
    ref.listen<bool>(
      cifrasPartidaProvider.select((p) => p?.terminada ?? false),
      (_, fin) {
        if (fin) context.pushReplacement('/game/$kCifrasId/result');
      },
    );
    if (p == null) return const CifrasNoPartida();
    final ronda = p.rapida?.rondaNumero ?? p.view?.ronda ?? 1;
    return CifrasLeaveGuard(
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Column(
              children: [
                InfiltradoTopBar(title: CifrasTexts.tituloRonda(ronda)),
                Expanded(child: p.rapido ? _Rapida(p) : _Normal(p)),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
          padding: const EdgeInsets.only(top: 8, bottom: 12),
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

String _cifraVista(CifraCartaView c, double x, {bool abreviar = true}) =>
    CifrasTexts.cifraConUnidad(
      x,
      unidad: c.unidad,
      decimales: c.decimales,
      escala: c.escala,
      abreviar: abreviar,
    );

// ---------------------------------------------------------------------------
// Modo normal: se pasa el móvil
// ---------------------------------------------------------------------------

class _Normal extends ConsumerWidget {
  const _Normal(this.p);

  final CifrasPartida p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = p.view;
    final activo = p.activo;
    if (v == null || activo == null) return const SizedBox.shrink();
    final store = ref.read(cifrasPartidaProvider.notifier);
    final jugador = p.jugador(activo);

    // Tapado: solo el nombre, nada de la carta ni de lo secreto.
    if (p.tapado) {
      final nombre = jugador.name;
      final etiqueta = switch ((v.fase, v.mecanica)) {
        (CifrasFase.eleccion, _) => CifrasTexts.soySabio(nombre),
        (_, CifrasMecanica.farol) => CifrasTexts.soyVotar(nombre),
        _ => CifrasTexts.soyResponder(nombre),
      };
      return PassPhoneCover(
        player: jugador,
        heading: CifrasTexts.pasaElMovil,
        progress: CifrasTexts.progresoRonda(v.ronda),
        buttonLabel: etiqueta,
        onContinue: () {
          AppFeedback.medium();
          playSound(AppSound.card);
          store.destapar();
        },
      );
    }

    switch (v.fase) {
      case CifrasFase.eleccion:
        return _Sabio(v: v, jugador: jugador, store: store);
      case CifrasFase.respuestas:
        if (v.pendientes.isEmpty) return _Listo(store: store);
        return switch (v.mecanica) {
          CifrasMecanica.aOjo => _RespuestaAOjo(v: v, p: p, store: store),
          CifrasMecanica.masMenos => _RespuestaMasMenos(v: v, p: p, store: store),
          CifrasMecanica.farol => _VotoFarol(v: v, p: p, store: store),
        };
      case CifrasFase.revelado:
        return _Revelado(p: p, v: v, store: store);
      case CifrasFase.fin:
        return const SizedBox.shrink();
    }
  }
}

CifraCarta _carta(CifraCartaView c) => CifraCarta(
  categoria: c.categoria,
  pregunta: c.pregunta,
  fechaDato: c.fechaDato,
  estable: c.estable,
);

class _RespuestaAOjo extends StatelessWidget {
  const _RespuestaAOjo({required this.v, required this.p, required this.store});

  final CifrasView v;
  final CifrasPartida p;
  final CifrasStore store;

  @override
  Widget build(BuildContext context) {
    final c = v.carta;
    return _Pagina(
      children: [
        CifrasJugadorLinea(p.jugador(v.yo)),
        const SizedBox(height: 12),
        _carta(c),
        const SizedBox(height: 16),
        CifrasNumberInput(
          // Una entrada nueva por jugador y ronda: nadie hereda la cifra del anterior.
          key: ValueKey('${p.id}-${v.ronda}-${v.yo}'),
          decimales: c.decimales,
          unidad: c.unidad,
          anio: CifrasTexts.esAnio(c.escala, c.unidad),
          mostrarEscalas: c.escala == CifraEscala.log,
          permitirCero: c.escala == CifraEscala.lineal,
          onSubmitted: (x) {
            AppFeedback.light();
            playSound(AppSound.tap);
            store.responder(x);
          },
        ),
      ],
    );
  }
}

/// Dos botones grandes, uno encima del otro (caben con letra grande).
class _Opciones extends StatelessWidget {
  const _Opciones({required this.opciones});

  final List<(String texto, String semantica, VoidCallback onTap)> opciones;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, o) in opciones.indexed) ...[
        if (i > 0) const SizedBox(height: 12),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
          onPressed: o.$3,
          child: Text(o.$1, semanticsLabel: o.$2, textAlign: TextAlign.center),
        ),
      ],
    ],
  );
}

class _RespuestaMasMenos extends StatelessWidget {
  const _RespuestaMasMenos({required this.v, required this.p, required this.store});

  final CifrasView v;
  final CifrasPartida p;
  final CifrasStore store;

  @override
  Widget build(BuildContext context) {
    final c = v.carta;
    return _Pagina(
      children: [
        CifrasJugadorLinea(p.jugador(v.yo)),
        const SizedBox(height: 12),
        _carta(c),
        const SizedBox(height: 12),
        if (v.referencia != null)
          CifraRecuadro(
            etiqueta: CifrasTexts.referenciaTitulo,
            cifra: _cifraVista(c, v.referencia!),
          ),
        const SizedBox(height: 12),
        const Text(
          CifrasTexts.preguntaMasMenos,
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        const SizedBox(height: 12),
        _Opciones(
          opciones: [
            (CifrasTexts.mas, CifrasTexts.masSemantica, () {
              AppFeedback.light();
              store.votarMasMenos(MasMenos.mas);
            }),
            (CifrasTexts.menos, CifrasTexts.menosSemantica, () {
              AppFeedback.light();
              store.votarMasMenos(MasMenos.menos);
            }),
          ],
        ),
      ],
    );
  }
}

class _Sabio extends StatelessWidget {
  const _Sabio({required this.v, required this.jugador, required this.store});

  final CifrasView v;
  final Player jugador;
  final CifrasStore store;

  @override
  Widget build(BuildContext context) {
    final c = v.carta;
    final valor = v.valorSabio;
    final falsa = v.falsaSabio;
    return _Pagina(
      children: [
        CifrasJugadorLinea(jugador),
        const SizedBox(height: 8),
        const Text(
          CifrasTexts.eresSabio,
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        const SizedBox(height: 12),
        _carta(c),
        const SizedBox(height: 12),
        if (valor != null)
          CifraRecuadro(
            etiqueta: CifrasTexts.valorSoloTu,
            cifra: _cifraVista(c, valor),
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
                CifrasTexts.ensenarVerdad(_cifraVista(c, valor, abreviar: false)),
                CifrasTexts.ensenarVerdad(_cifraVista(c, valor, abreviar: false)),
                () {
                  AppFeedback.light();
                  store.elegirFarol(false);
                },
              ),
              (
                CifrasTexts.marcarFarol(_cifraVista(c, falsa, abreviar: false)),
                CifrasTexts.marcarFarol(_cifraVista(c, falsa, abreviar: false)),
                () {
                  AppFeedback.light();
                  store.elegirFarol(true);
                },
              ),
            ],
          ),
        const SizedBox(height: 12),
        const Text(
          CifrasTexts.sabioAviso,
          textAlign: TextAlign.center,
          style: TextStyle(color: GameColors.mutedText, fontSize: 13),
        ),
      ],
    );
  }
}

class _VotoFarol extends StatelessWidget {
  const _VotoFarol({required this.v, required this.p, required this.store});

  final CifrasView v;
  final CifrasPartida p;
  final CifrasStore store;

  @override
  Widget build(BuildContext context) {
    final c = v.carta;
    final mostrada = v.cifraMostrada;
    final sabio = v.sabio == null ? '?' : p.nombre(v.sabio!);
    return _Pagina(
      children: [
        CifrasJugadorLinea(p.jugador(v.yo)),
        const SizedBox(height: 12),
        _carta(c),
        const SizedBox(height: 12),
        if (mostrada != null)
          CifraRecuadro(
            etiqueta: CifrasTexts.cifraQueEnsena(sabio),
            cifra: _cifraVista(c, mostrada),
            destacado: true,
          ),
        const SizedBox(height: 12),
        const Text(
          CifrasTexts.preguntaFarol,
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        const SizedBox(height: 12),
        _Opciones(
          opciones: [
            (CifrasTexts.verdad, CifrasTexts.verdad, () {
              AppFeedback.light();
              store.votarFarol(VotoFarol.verdad);
            }),
            (CifrasTexts.farol, CifrasTexts.farol, () {
              AppFeedback.light();
              store.votarFarol(VotoFarol.farol);
            }),
          ],
        ),
      ],
    );
  }
}

/// Todos han respondido: nada secreto en pantalla, solo el botón de revelar.
class _Listo extends StatelessWidget {
  const _Listo({required this.store});

  final CifrasStore store;

  @override
  Widget build(BuildContext context) => InfiltradoBody(
    footer: FilledButton(
      onPressed: () {
        AppFeedback.medium();
        playSound(AppSound.card);
        store.revelar();
      },
      child: const Text(CifrasTexts.revelar),
    ),
    children: [
      Center(child: AppIcon.checkCircle.widget(size: 56)),
      const SizedBox(height: 12),
      const SlabText(CifrasTexts.todosHanRespondido, size: 24),
      const SizedBox(height: 8),
      const Text(
        CifrasTexts.reveladValor,
        textAlign: TextAlign.center,
        style: TextStyle(color: GameColors.mutedText, fontSize: 16),
      ),
    ],
  );
}

// ---------------------------------------------------------------------------
// Revelado
// ---------------------------------------------------------------------------

/// Valor real de la carta con su fuente.
class _ValorReal extends StatelessWidget {
  const _ValorReal({required this.cifra, required this.fuente});

  final String cifra;
  final String fuente;

  @override
  Widget build(BuildContext context) => CifraRecuadro(
    etiqueta: CifrasTexts.valorReal,
    cifra: cifra,
    destacado: true,
    pie: CifrasTexts.fuente(fuente),
  );
}

/// Una fila de la tabla del revelado: avatar, nombre, detalle y una marca.
class _Fila extends StatelessWidget {
  const _Fila({required this.p, required this.id, required this.detalle, this.marca});

  final CifrasPartida p;
  final String id;
  final String detalle;
  final Widget? marca;

  @override
  Widget build(BuildContext context) {
    final jugador = p.jugador(id);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          PlayerAvatar(jugador, size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(jugador.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(detalle, style: const TextStyle(color: GameColors.mutedText)),
              ],
            ),
          ),
          if (marca != null) ...[const SizedBox(width: 8), marca!],
        ],
      ),
    );
  }
}

class _Revelado extends StatelessWidget {
  const _Revelado({required this.p, required this.v, required this.store});

  final CifrasPartida p;
  final CifrasView v;
  final CifrasStore store;

  @override
  Widget build(BuildContext context) {
    final rev = v.revelacion;
    final item = p.item;
    if (rev == null || item == null) return const SizedBox.shrink();
    final c = v.carta;
    final ultima = v.ronda >= v.rondasTotal;

    final filas = <Widget>[];
    switch (v.mecanica) {
      case CifrasMecanica.aOjo:
        for (final f in ordenarPorCercania(item, rev.respuestas)) {
          filas.add(
            _Fila(
              p: p,
              id: f.id,
              detalle: _cifraVista(c, f.respuesta, abreviar: false),
              marca: f.clavado
                  ? const Text(
                      CifrasTexts.clavado,
                      style: TextStyle(
                        color: AppColors.gold,
                        fontWeight: FontWeight.w800,
                      ),
                    )
                  : null,
            ),
          );
        }
      case CifrasMecanica.masMenos:
        for (final e in rev.votosMasMenos.entries) {
          filas.add(_filaVoto(e.key, CifrasTexts.votoMasMenos(e.value), rev.deltas[e.key] ?? 0));
        }
      case CifrasMecanica.farol:
        for (final e in rev.votosFarol.entries) {
          filas.add(_filaVoto(e.key, CifrasTexts.votoFarol(e.value), rev.deltas[e.key] ?? 0));
        }
    }

    return _Pagina(
      footer: FilledButton(
        onPressed: () {
          AppFeedback.light();
          playSound(AppSound.tap);
          store.continuar();
        },
        child: Text(
          ultima ? CifrasTexts.verResultado : CifrasTexts.siguienteRonda,
          textAlign: TextAlign.center,
        ),
      ),
      children: [
        _carta(c),
        const SizedBox(height: 12),
        _ValorReal(cifra: _cifraVista(c, rev.valorReal), fuente: c.fuente),
        if (v.mecanica == CifrasMecanica.masMenos && v.referencia != null) ...[
          const SizedBox(height: 8),
          Text(
            CifrasTexts.referenciaValor(_cifraVista(c, v.referencia!)),
            textAlign: TextAlign.center,
            style: const TextStyle(color: GameColors.mutedText),
          ),
        ],
        if (v.mecanica == CifrasMecanica.farol && rev.esFarol != null && v.sabio != null) ...[
          const SizedBox(height: 8),
          Text(
            CifrasTexts.sabioEnsenoFarol(p.nombre(v.sabio!), rev.esFarol!),
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          if (v.cifraMostrada != null)
            Text(
              CifrasTexts.cifraMostrada(_cifraVista(c, v.cifraMostrada!, abreviar: false)),
              textAlign: TextAlign.center,
              style: const TextStyle(color: GameColors.mutedText),
            ),
        ],
        const SizedBox(height: 8),
        ...filas,
        const SizedBox(height: 12),
        CifrasConsecuencias(
          deltas: rev.deltas,
          modo: p.modo,
          nombre: p.nombre,
          roundKey: 'cifras-${p.id}-${v.ronda}',
        ),
      ],
    );
  }

  Widget _filaVoto(String id, String voto, int delta) => _Fila(
    p: p,
    id: id,
    detalle: voto,
    marca: delta > 0
        ? AppIcon.check.widget(size: 22, semanticLabel: CifrasTexts.acerto)
        : AppIcon.cancel.widget(size: 22, semanticLabel: CifrasTexts.fallo),
  );
}

// ---------------------------------------------------------------------------
// A viva voz
// ---------------------------------------------------------------------------

class _Rapida extends ConsumerWidget {
  const _Rapida(this.p);

  final CifrasPartida p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = p.rapida!;
    final store = ref.read(cifrasPartidaProvider.notifier);
    final item = r.item;
    final carta = CifraCarta(
      categoria: item.categoria,
      pregunta: item.pregunta,
      fechaDato: item.fechaDato,
      estable: item.estable,
    );
    final esMasMenos = r.mecanica == CifrasMecanica.masMenos;
    final referencia = esMasMenos && r.referencia != null
        ? CifraRecuadro(
            etiqueta: CifrasTexts.referenciaTitulo,
            cifra: cifraDeItem(item, r.referencia!),
          )
        : null;
    final valor = _ValorReal(
      cifra: cifraDeItem(item, item.valor),
      fuente: item.fuente,
    );
    final etiquetaSiguiente = r.esUltima ? CifrasTexts.verResultado : CifrasTexts.siguienteRonda;

    switch (r.fase) {
      case CifrasRapidaFase.pregunta:
        return _Pagina(
          footer: FilledButton(
            onPressed: () {
              AppFeedback.medium();
              store.revelarValor();
            },
            child: const Text(CifrasTexts.revelarValor),
          ),
          children: [
            carta,
            if (referencia != null) ...[const SizedBox(height: 12), referencia],
            const SizedBox(height: 16),
            const Text(
              CifrasTexts.decididAVivaVoz,
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            const SizedBox(height: 6),
            Text(
              r.sinCuadra
                  ? CifrasTexts.instruccionSinCuadra
                  : esMasMenos
                  ? CifrasTexts.instruccionMasMenos
                  : CifrasTexts.instruccionAOjo,
              textAlign: TextAlign.center,
              style: const TextStyle(color: GameColors.mutedText, fontSize: 16),
            ),
          ],
        );
      case CifrasRapidaFase.valor:
        if (r.sinCuadra) {
          return _Pagina(
            footer: FilledButton(
              onPressed: () {
                AppFeedback.light();
                store.siguienteRapida();
              },
              child: Text(r.esUltima ? CifrasTexts.verResultado : CifrasTexts.siguienteCarta),
            ),
            children: [
              carta,
              const SizedBox(height: 12),
              valor,
              if (referencia != null) ...[const SizedBox(height: 12), referencia],
            ],
          );
        }
        return _RapidaValor(
          key: ValueKey('${p.id}-${r.rondaNumero}'),
          p: p,
          carta: carta,
          valor: valor,
          referencia: referencia,
          store: store,
        );
      case CifrasRapidaFase.resultado:
        return _Pagina(
          footer: FilledButton(
            onPressed: () {
              AppFeedback.light();
              playSound(AppSound.tap);
              store.siguienteRapida();
            },
            child: Text(etiquetaSiguiente, textAlign: TextAlign.center),
          ),
          children: [
            valor,
            const SizedBox(height: 12),
            CifrasConsecuencias(
              deltas: r.deltas,
              modo: p.modo,
              nombre: p.nombre,
              roundKey: 'cifras-${p.id}-${r.rondaNumero}',
            ),
          ],
        );
      case CifrasRapidaFase.fin:
        return const SizedBox.shrink();
    }
  }
}

/// Tras revelar el valor: se toca quién acertó (M1: quién se acercó más, quién
/// se fue más lejos...; M2: quién falló) y se anotan los puntos.
class _RapidaValor extends StatefulWidget {
  const _RapidaValor({
    super.key,
    required this.p,
    required this.carta,
    required this.valor,
    required this.referencia,
    required this.store,
  });

  final CifrasPartida p;
  final Widget carta;
  final Widget valor;
  final Widget? referencia;
  final CifrasStore store;

  @override
  State<_RapidaValor> createState() => _RapidaValorState();
}

class _RapidaValorState extends State<_RapidaValor> {
  final _cercanos = <String>{};
  final _segundos = <String>{};
  final _lejanos = <String>{};
  final _fallan = <String>{};
  bool _clavado = false;

  CifrasRapida get _r => widget.p.rapida!;
  List<String> get _ids => _r.jugadores;
  bool get _esAOjo => _r.mecanica == CifrasMecanica.aOjo;
  bool get _valido => !_esAOjo || _cercanos.isNotEmpty;

  /// Marca o desmarca [id] en [grupo]; en M1 un jugador solo está en un grupo.
  void _toggle(Set<String> grupo, String id) {
    AppFeedback.selection();
    setState(() {
      if (!grupo.remove(id)) {
        if (_esAOjo) {
          _cercanos.remove(id);
          _segundos.remove(id);
          _lejanos.remove(id);
        }
        grupo.add(id);
      }
      if (_cercanos.isEmpty) _clavado = false;
    });
  }

  void _anotar() {
    final puntos = _esAOjo
        ? puntuarAOjoRapido(
            jugadores: _ids,
            cercanos: _cercanos,
            clavado: _clavado,
            segundos: _segundos,
            lejanos: _lejanos,
          )
        : puntuarMasMenosRapido(jugadores: _ids, fallan: _fallan);
    AppFeedback.medium();
    widget.store.anotar(puntos);
  }

  Widget _grupo(String titulo, Set<String> sel, {String? ayuda}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      CifrasSeccion(titulo),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final id in _ids)
            FilterChip(
              avatar: PlayerAvatar(widget.p.jugador(id), size: 24),
              label: Text(widget.p.nombre(id)),
              selected: sel.contains(id),
              showCheckmark: false,
              onSelected: (_) => _toggle(sel, id),
            ),
        ],
      ),
      if (ayuda != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            ayuda,
            style: const TextStyle(color: GameColors.mutedText, fontSize: 13),
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final n = _ids.length;
    return _Pagina(
      footer: FilledButton(
        onPressed: _valido ? _anotar : null,
        child: Text(
          _valido ? CifrasTexts.anotar : CifrasTexts.eligeAlMenosUno,
          textAlign: TextAlign.center,
        ),
      ),
      children: [
        widget.carta,
        const SizedBox(height: 12),
        widget.valor,
        if (widget.referencia != null) ...[
          const SizedBox(height: 12),
          widget.referencia!,
        ],
        if (_esAOjo) ...[
          _grupo(CifrasTexts.quienSeAcercoMas, _cercanos),
          if (_cercanos.isNotEmpty)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(CifrasTexts.loClavo),
              value: _clavado,
              onChanged: (v) {
                AppFeedback.selection();
                setState(() => _clavado = v);
              },
            ),
          if (n >= 5) _grupo(CifrasTexts.quienFueSegundo, _segundos),
          if (n >= 3) _grupo(CifrasTexts.quienSeFueMasLejos, _lejanos),
        ] else
          _grupo(CifrasTexts.quienFallo, _fallan, ayuda: CifrasTexts.nadieFallo),
      ],
    );
  }
}
