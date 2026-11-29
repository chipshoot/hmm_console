import '../../../../core/llm/contract/contract.dart';

/// Prompt for reading one pink slip with the user's AI provider.
const insuranceCardLlmPrompt =
    'Read this proof-of-insurance card (pink slip). Fill only what is printed '
    'on it; leave anything absent null. insurer is the insurance company; '
    'policyNumber the policy number as printed. Give effectiveDate and '
    'expiryDate as YYYY-MM-DD; when a numeric date could be read day-first '
    'or month-first, choose the reading that makes the expiry date fall '
    'after the effective date, and leave both null if you cannot tell. '
    'vin is the 17-character vehicle identification number; vehicleYear, '
    'vehicleMake and vehicleModel describe the insured vehicle; '
    'namedInsured is the insured person or company.';

Map<String, Object?> _nullable(String type) => {
  'type': [type, 'null'],
};

const _fields = [
  'insurer',
  'policyNumber',
  'effectiveDate',
  'expiryDate',
  'vin',
  'vehicleYear',
  'vehicleMake',
  'vehicleModel',
  'namedInsured',
];

/// Strict compatible: every property required, all nullable.
final insuranceCardLlmSchema = LlmJsonSchema(
  name: 'record_insurance_card',
  schema: {
    'type': 'object',
    'additionalProperties': false,
    'properties': {for (final f in _fields) f: _nullable('string')},
    'required': _fields,
  },
);
