import 'package:material_ui/material_ui.dart';

typedef DialogBottomSheetListener = bool Function(DraggableScrollableNotification draggableScrollableNotification);

class Dialog {
  final bool isDismissible;
  final bool showCloseButton;
  final Widget? bottomSheetTitle;
  final Color dropDownBackgroundColor;
  final DialogBottomSheetListener? bottomSheetListener;
  final Widget? widget;
  final double? height;

  /// Abre o sheet dentro da área segura: não passa por baixo da status bar nem do notch (padrão). A base (barra de
  /// navegação/gestos) fica sempre protegida pelo `SafeArea` do corpo.
  final bool useSafeArea;

  /// Altura máxima do sheet; o conteúdo maior rola dentro dele. Nulo: até a altura da tela.
  final double? maxHeight;

  Dialog({
    Key? key,
    this.isDismissible = true,
    this.showCloseButton = true,
    this.bottomSheetTitle,
    this.dropDownBackgroundColor = Colors.transparent,
    this.bottomSheetListener,
    this.widget,
    this.height,
    this.useSafeArea = true,
    this.maxHeight,
  });
}

class DialogBottomSheet {
  Dialog dropDown;

  DialogBottomSheet(this.dropDown);

  /// Abre o sheet; completa com o valor passado ao `Navigator.pop` (ou `null` ao fechar pelo X/arrastar).
  Future<T?> showModal<T>(BuildContext context) {
    return showModalBottomSheet<T>(
      backgroundColor: Theme.of(context).colorScheme.surface,
      isScrollControlled: true,
      useSafeArea: dropDown.useSafeArea,
      // Largura máxima padrão do Material 3 (640), mantida quando a altura é limitada.
      constraints: dropDown.maxHeight == null ? null : BoxConstraints(maxWidth: 640, maxHeight: dropDown.maxHeight!),
      // Sem a alça do tema (48 de altura): o título fica logo no topo; arrastar para fechar continua valendo.
      showDragHandle: false,
      enableDrag: dropDown.isDismissible,
      isDismissible: dropDown.isDismissible,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(15.0))),
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return SafeArea(child: DialogBottomSheetMainBody(dropDown: dropDown));
          },
        );
      },
    );
  }
}

class DialogBottomSheetMainBody extends StatefulWidget {
  final Dialog dropDown;

  const DialogBottomSheetMainBody({required this.dropDown, super.key});

  @override
  State<DialogBottomSheetMainBody> createState() => _DialogBottomSheetMainBodyState();
}

class _DialogBottomSheetMainBodyState extends State<DialogBottomSheetMainBody> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<DraggableScrollableNotification>(
      onNotification: widget.dropDown.bottomSheetListener,
      child: Container(
        height: widget.dropDown.height,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(15.0)),
        ),
        child: SingleChildScrollView(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(left: 15.0, right: 15.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Bottom sheet title text
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 8),
                        child: widget.dropDown.bottomSheetTitle ?? Container(),
                      ),
                    ),

                    // Done button
                    Visibility(
                      visible: widget.dropDown.showCloseButton,
                      child: Align(
                        alignment: Alignment.topRight,
                        child: IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: Icon(Icons.clear, color: Theme.of(context).colorScheme.onSurfaceVariant),
                          onPressed: () {
                            _onUnFocusKeyboardAndPop();
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
                child: Visibility(
                  visible: widget.dropDown.widget != null ? true : false,
                  child: widget.dropDown.widget != null ? widget.dropDown.widget! : Container(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onUnFocusKeyboardAndPop() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop();
  }
}
