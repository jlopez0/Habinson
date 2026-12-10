import 'package:material_ui/material_ui.dart';

import '../../../app/app_icons.dart';
import '../../../app/theme.dart';
import '../cifras_format.dart';

/// Textos visibles de la entrada numérica (los revisa A3.3).
abstract final class CifrasNumberInputTexts {
  static const hint = 'Teclea tu cifra';
  static const previewVacia =
      'Teclea una cifra y, si es grande, elige la escala.';
  static const previewDemasiado = 'Esa cifra es demasiado grande.';
  static const previewCero = 'La respuesta tiene que ser mayor que cero.';
  static const confirmar = 'Confirmar';
  static const coma = 'Coma decimal';
  static const borrar = 'Borrar la última cifra';
  static const borrarTodo = 'Borrar todo';

  /// Rótulo del botón de escala ("× mil").
  static String botonEscala(CifraMultiplicador m) => '× ${m.etiqueta}';

  /// Etiqueta accesible del botón de escala.
  static String semanticaEscala(CifraMultiplicador m, bool activa) =>
      'Multiplicar por ${m.etiqueta}${activa ? ', activado' : ''}';

  static String semanticaCifra(String texto) =>
      texto.isEmpty ? 'Sin cifra' : 'Cifra tecleada: $texto';
}

/// Entrada numérica del juego de cifras: teclado propio (0-9 y coma), botones
/// de escala (× mil, × millón, × mil millones) y vista previa en vivo del valor
/// resultante con formato es-ES.
///
/// Devuelve un `double?` por [onChanged] (en cada cambio; `null` si todavía no
/// hay una respuesta válida) y por [onSubmitted] (solo con una respuesta válida,
/// al pulsar el botón de confirmar, que solo aparece si hay [onSubmitted]).
///
/// El widget conserva su estado: para empezar de cero (otro jugador, otra
/// ronda) usa una `key` distinta. No hace scroll por sí mismo; colócalo en una
/// pantalla desplazable, porque con letra grande no cabe en 320x568.
class CifrasNumberInput extends StatefulWidget {
  const CifrasNumberInput({
    super.key,
    this.decimales = 0,
    this.unidad,
    this.anio = false,
    this.mostrarEscalas = true,
    this.permitirCero = false,
    this.onChanged,
    this.onSubmitted,
    this.textoConfirmar = CifrasNumberInputTexts.confirmar,
  });

  /// Decimales del item (0 a 2): con escala activa se admiten hasta 3 teclados,
  /// porque `1,234 mil` sigue siendo un entero.
  final int decimales;

  /// Unidad que se muestra junto a la vista previa ("habitantes", "años").
  final String? unidad;

  /// Años: sin separador de miles (1969, no 1.969).
  final bool anio;

  /// `false` oculta los botones de escala (años, porcentajes).
  final bool mostrarEscalas;

  /// Admite 0 como respuesta (escala `lineal`); en `log` no es una respuesta
  /// válida y se devuelve `null`.
  final bool permitirCero;

  final ValueChanged<double?>? onChanged;
  final ValueChanged<double>? onSubmitted;
  final String textoConfirmar;

  @override
  State<CifrasNumberInput> createState() => _CifrasNumberInputState();
}

class _CifrasNumberInputState extends State<CifrasNumberInput> {
  static const _maxEnteros = 9;
  static const _kTecla = 52.0;
  static const _gap = 8.0;

  String _raw = '';
  CifraMultiplicador _escala = CifraMultiplicador.unidad;

  int get _maxDecimales =>
      _escala == CifraMultiplicador.unidad ? widget.decimales : 3;

  bool get _hayEscala => widget.mostrarEscalas;

  /// Cifra parseada con la escala, sin filtrar por el cero.
  double? get _bruto => parseCifra(_raw, multiplicador: _escala.factor);

  /// Respuesta válida o `null`.
  double? get _valor {
    final v = _bruto;
    if (v == null) return null;
    if (v == 0 && !widget.permitirCero) return null;
    return v;
  }

  void _set(String raw, [CifraMultiplicador? escala]) {
    final e = escala ?? _escala;
    final max = e == CifraMultiplicador.unidad ? widget.decimales : 3;
    setState(() {
      _escala = e;
      _raw = limitarEntrada(raw, maxDecimales: max, maxEnteros: _maxEnteros);
    });
    widget.onChanged?.call(_valor);
  }

  void _digito(String d) {
    _set('$_raw$d');
  }

  void _coma() {
    if (_maxDecimales == 0 || _raw.contains(',')) return;
    _set('$_raw,');
  }

  void _borrar() {
    if (_raw.isEmpty) return;
    _set(_raw.substring(0, _raw.length - 1));
  }

  void _borrarTodo() {
    if (_raw.isEmpty) return;
    _set('');
  }

  void _alternarEscala(CifraMultiplicador m) {
    _set(_raw, _escala == m ? CifraMultiplicador.unidad : m);
  }

  @override
  Widget build(BuildContext context) {
    final valor = _valor;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Pantalla(
          texto: formatearEntrada(_raw, anio: widget.anio),
          pista: CifrasNumberInputTexts.hint,
        ),
        const SizedBox(height: _gap),
        _Vista(
          raw: _raw,
          bruto: _bruto,
          valor: valor,
          decimales: widget.decimales,
          anio: widget.anio,
          unidad: widget.unidad,
          escala: _escala,
        ),
        if (_hayEscala) ...[
          const SizedBox(height: _gap),
          Wrap(
            spacing: _gap,
            runSpacing: _gap,
            children: [
              for (final m in CifraMultiplicador.values)
                if (m != CifraMultiplicador.unidad)
                  _BotonEscala(
                    multiplicador: m,
                    activo: _escala == m,
                    onTap: () => _alternarEscala(m),
                  ),
            ],
          ),
        ],
        const SizedBox(height: _gap),
        // Las teclas son objetivos fijos: su letra crece como mucho a 1,4 para
        // que el teclado no se coma la pantalla con letra muy grande.
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.4,
          child: _Teclado(
            comaActiva: _maxDecimales > 0 && !_raw.contains(','),
            borrarActivo: _raw.isNotEmpty,
            onDigito: _digito,
            onComa: _coma,
            onBorrar: _borrar,
            onBorrarTodo: _borrarTodo,
            gap: _gap,
            alto: _kTecla,
          ),
        ),
        if (widget.onSubmitted != null) ...[
          const SizedBox(height: _gap),
          FilledButton(
            onPressed: valor == null ? null : () => widget.onSubmitted!(valor),
            child: Text(widget.textoConfirmar, textAlign: TextAlign.center),
          ),
        ],
      ],
    );
  }
}

/// Lo tecleado, en grande, en una sola línea que se reduce si no cabe.
class _Pantalla extends StatelessWidget {
  const _Pantalla({required this.texto, required this.pista});

  final String texto;
  final String pista;

  @override
  Widget build(BuildContext context) {
    final vacio = texto.isEmpty;
    return Semantics(
      container: true,
      liveRegion: true,
      label: CifrasNumberInputTexts.semanticaCifra(texto),
      child: ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          alignment: Alignment.centerRight,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.outline),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              vacio ? pista : texto,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontFamily: vacio ? AppFonts.body : AppFonts.display,
                fontSize: vacio ? 18 : 36,
                color: vacio ? AppColors.textMuted : AppColors.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Valor resultante con formato es-ES (y abreviado si procede).
class _Vista extends StatelessWidget {
  const _Vista({
    required this.raw,
    required this.bruto,
    required this.valor,
    required this.decimales,
    required this.anio,
    required this.unidad,
    required this.escala,
  });

  final String raw;
  final double? bruto;
  final double? valor;
  final int decimales;
  final bool anio;
  final String? unidad;
  final CifraMultiplicador escala;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final String texto;
    var aviso = false;
    if (raw.isEmpty) {
      texto = CifrasNumberInputTexts.previewVacia;
    } else if (bruto == null) {
      texto = CifrasNumberInputTexts.previewDemasiado;
      aviso = true;
    } else if (valor == null) {
      texto = CifrasNumberInputTexts.previewCero;
      aviso = true;
    } else {
      final completo = formatCifra(valor!, decimales: decimales, anio: anio);
      final abrev = anio ? null : abreviarCifra(valor!);
      final u = (unidad == null || unidad!.isEmpty) ? '' : ' $unidad';
      texto = abrev == null ? '= $completo$u' : '= $completo$u ($abrev)';
    }
    return Semantics(
      container: true,
      liveRegion: true,
      child: Text(
        texto,
        textAlign: TextAlign.center,
        style: theme.titleMedium?.copyWith(
          color: aviso
              ? AppColors.danger
              : (valor == null ? AppColors.textMuted : AppColors.gold),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _BotonEscala extends StatelessWidget {
  const _BotonEscala({
    required this.multiplicador,
    required this.activo,
    required this.onTap,
  });

  final CifraMultiplicador multiplicador;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      selected: activo,
      label: CifrasNumberInputTexts.semanticaEscala(multiplicador, activo),
      onTap: onTap,
      child: ExcludeSemantics(
        child: Material(
          color: activo
              ? AppColors.gold.withValues(alpha: 0.22)
              : AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: activo ? AppColors.gold : AppColors.outline,
              width: activo ? 2 : 1,
            ),
          ),
          child: InkWell(
            onTap: () {
              onTap();
            },
            borderRadius: BorderRadius.circular(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    CifrasNumberInputTexts.botonEscala(multiplicador),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: activo ? AppColors.gold : AppColors.text,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Teclado extends StatelessWidget {
  const _Teclado({
    required this.comaActiva,
    required this.borrarActivo,
    required this.onDigito,
    required this.onComa,
    required this.onBorrar,
    required this.onBorrarTodo,
    required this.gap,
    required this.alto,
  });

  final bool comaActiva;
  final bool borrarActivo;
  final ValueChanged<String> onDigito;
  final VoidCallback onComa;
  final VoidCallback onBorrar;
  final VoidCallback onBorrarTodo;
  final double gap;
  final double alto;

  @override
  Widget build(BuildContext context) {
    Widget fila(List<Widget> teclas) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < teclas.length; i++) ...[
            if (i > 0) SizedBox(width: gap),
            Expanded(child: teclas[i]),
          ],
        ],
      ),
    );

    Widget digito(String d) => _Tecla(
      alto: alto,
      semantica: d,
      onTap: () => onDigito(d),
      child: Text(d, style: _estiloTecla),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        fila([digito('1'), digito('2'), digito('3')]),
        SizedBox(height: gap),
        fila([digito('4'), digito('5'), digito('6')]),
        SizedBox(height: gap),
        fila([digito('7'), digito('8'), digito('9')]),
        SizedBox(height: gap),
        fila([
          _Tecla(
            alto: alto,
            semantica: CifrasNumberInputTexts.coma,
            onTap: comaActiva ? onComa : null,
            child: const Text(',', style: _estiloTecla),
          ),
          digito('0'),
          _Tecla(
            alto: alto,
            semantica: CifrasNumberInputTexts.borrar,
            onTap: borrarActivo ? onBorrar : null,
            onLongPress: borrarActivo ? onBorrarTodo : null,
            child: AppIcon.undo.widget(size: 26),
          ),
        ]),
      ],
    );
  }
}

const _estiloTecla = TextStyle(
  fontSize: 24,
  fontWeight: FontWeight.w700,
  color: AppColors.text,
);

class _Tecla extends StatelessWidget {
  const _Tecla({
    required this.alto,
    required this.semantica,
    required this.child,
    required this.onTap,
    this.onLongPress,
  });

  final double alto;
  final String semantica;
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final activa = onTap != null;
    return Semantics(
      container: true,
      button: true,
      enabled: activa,
      label: semantica,
      onTap: onTap,
      onLongPress: onLongPress,
      child: ExcludeSemantics(
        child: Opacity(
          opacity: activa ? 1 : 0.4,
          child: Material(
            color: AppColors.surfaceHigh,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: AppColors.outline),
            ),
            child: InkWell(
              onTap: onTap,
              onLongPress: onLongPress,
              borderRadius: BorderRadius.circular(14),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: alto, minWidth: 48),
                child: Center(child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
