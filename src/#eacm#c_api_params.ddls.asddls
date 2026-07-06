@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'eACM API - Configuration Parameter'
@Metadata.allowExtensions: true
@Search.searchable: true

@UI.headerInfo: {
  typeName:       'Parameter',
  typeNamePlural: 'Configuration Parameters',
  title:          { type: #STANDARD, value: 'ParameterId' },
  description:    { value: 'Description' }
}

define root view entity /EACM/C_API_PARAMS
  provider contract transactional_query
  as projection on /EACM/I_API_PARAMS
{
  @UI: {
    lineItem:       [{ position: 10, label: 'Parameter ID' }],
    identification: [{ position: 10, label: 'Parameter ID' }],
    selectionField: [{ position: 10 }]
  }
  @EndUserText.label: 'Parameter ID'
  @Search.defaultSearchElement: true
  key ParameterId,

  @UI: {
    lineItem:       [{ position: 20, label: 'Value' }],
    identification: [{ position: 20, label: 'Value' }]
  }
  @EndUserText.label: 'Value'
  @Search.defaultSearchElement: true
      Value,

  @UI: {
    lineItem:       [{ position: 30, label: 'Description' }],
    identification: [{ position: 30, label: 'Description' }]
  }
  @UI.multiLineText: true
  @EndUserText.label: 'Description'
      Description
}
