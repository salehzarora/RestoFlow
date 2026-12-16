import 'modifier.dart';

typedef MenuGroupRules = ({
  String selectionType,
  int minSelect,
  int? maxSelect,
  bool isRequired,
  bool allowQuantity,
  int? maxQuantity,
});

extension GroupSelectionRules on Modifier {
  MenuGroupRules get rules => (
    selectionType: selectionType,
    minSelect: minSelect,
    maxSelect: maxSelect,
    isRequired: isRequired,
    allowQuantity: allowQuantity,
    maxQuantity: maxQuantity,
  );
}
