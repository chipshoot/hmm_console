import '../../../../core/llm/contract/contract.dart';
import '../../domain/receipts/fuel/fuel_receipt_draft.dart';

/// Prompt for AI fuel receipt reading. The profile block is hints only: the
/// app never runs anything the AI writes.
const fuelLlmPrompt =
    'Extract this fuel (gas station) receipt. Fill only fields present on '
    'the receipt; leave anything absent null. Use ISO yyyy-MM-dd for the '
    'date. Give unitPrice exactly as printed, per litre or per gallon, '
    'without converting units. volumeUnit is "L" or "gal". Report each '
    'discount amount as printed. Also fill profile: name is the store name; '
    'keywords are literal text printed in the store header that identifies '
    'this store; labels lists, for each field, the literal label text '
    'printed next to that value on this receipt (copy it exactly, an empty '
    'list when there is none); priceInCents is true when the unit price is '
    'printed in cents; discountLabels are the literal printed discount line '
    'labels. Do not write patterns or regular expressions anywhere.';

Map<String, Object?> _nullable(String type, [String? description]) => {
  'type': [type, 'null'],
  'description': ?description,
};

/// Strict compatible: every property required, optionals nullable, no extra
/// properties.
final fuelLlmSchema = LlmJsonSchema(
  name: 'record_fuel_receipt',
  schema: {
    'type': 'object',
    'additionalProperties': false,
    'properties': {
      'stationName': _nullable('string'),
      'stationAddress': _nullable('string'),
      'date': _nullable('string', 'ISO date yyyy-MM-dd'),
      'volume': _nullable('number'),
      'volumeUnit': {
        'type': ['string', 'null'],
        'enum': ['L', 'gal', null],
      },
      'unitPrice': _nullable('number', 'Per-unit price as printed'),
      'subtotal': _nullable('number'),
      'total': _nullable('number'),
      'currency': _nullable('string', 'ISO 4217 code, e.g. CAD'),
      'grade': _nullable('string'),
      'receiptNumber': _nullable('string'),
      'discounts': {
        'type': 'array',
        'items': {
          'type': 'object',
          'additionalProperties': false,
          'properties': {
            'label': {'type': 'string'},
            'amount': {'type': 'number'},
          },
          'required': ['label', 'amount'],
        },
      },
      'profile': {
        'type': 'object',
        'additionalProperties': false,
        'properties': {
          'name': _nullable('string'),
          'keywords': {
            'type': 'array',
            'items': {'type': 'string'},
          },
          'labels': {
            'type': 'object',
            'additionalProperties': false,
            'properties': {
              for (final f in FuelField.values)
                f.name: {
                  'type': 'array',
                  'items': {'type': 'string'},
                },
            },
            'required': [for (final f in FuelField.values) f.name],
          },
          'priceInCents': {'type': 'boolean'},
          'discountLabels': {
            'type': 'array',
            'items': {'type': 'string'},
          },
        },
        'required': [
          'name',
          'keywords',
          'labels',
          'priceInCents',
          'discountLabels',
        ],
      },
    },
    'required': [
      'stationName',
      'stationAddress',
      'date',
      'volume',
      'volumeUnit',
      'unitPrice',
      'subtotal',
      'total',
      'currency',
      'grade',
      'receiptNumber',
      'discounts',
      'profile',
    ],
  },
);
