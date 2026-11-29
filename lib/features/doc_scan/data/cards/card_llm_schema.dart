import '../../../../core/llm/contract/contract.dart';

/// Prompt for reading one business card with the user's AI provider.
const cardLlmPrompt =
    'Read this business card. Fill only what is printed on it; leave '
    'anything absent null (or an empty list). Keep every name in the script '
    'it is printed in. For a Chinese name, give familyName and givenName '
    '(e.g. 欧阳明 → 欧阳 and 明). When a Chinese card also prints a '
    'Latin-script name, put it in englishName. organization is the company '
    'or organization; jobTitle the position; department the department or '
    'division. For each phone give the number as printed and its kind: '
    'mobile, work, fax or other. Give the website as printed and the full '
    'address on one line.';

Map<String, Object?> _nullable(String type) => {
  'type': [type, 'null'],
};

/// Strict compatible: every property required, optionals nullable.
final cardLlmSchema = LlmJsonSchema(
  name: 'record_business_card',
  schema: {
    'type': 'object',
    'additionalProperties': false,
    'properties': {
      'fullName': _nullable('string'),
      'familyName': _nullable('string'),
      'givenName': _nullable('string'),
      'englishName': _nullable('string'),
      'organization': _nullable('string'),
      'jobTitle': _nullable('string'),
      'department': _nullable('string'),
      'website': _nullable('string'),
      'address': _nullable('string'),
      'phones': {
        'type': 'array',
        'items': {
          'type': 'object',
          'additionalProperties': false,
          'properties': {
            'number': {'type': 'string'},
            'kind': {
              'type': 'string',
              'enum': ['mobile', 'work', 'fax', 'other'],
            },
          },
          'required': ['number', 'kind'],
        },
      },
      'emails': {
        'type': 'array',
        'items': {'type': 'string'},
      },
    },
    'required': [
      'fullName',
      'familyName',
      'givenName',
      'englishName',
      'organization',
      'jobTitle',
      'department',
      'website',
      'address',
      'phones',
      'emails',
    ],
  },
);
