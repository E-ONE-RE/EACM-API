@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'eACM API - Configuration Parameter (root)'
@ObjectModel.semanticKey: ['ParameterId']

define root view entity /EACM/I_API_PARAMS
  as select from /eacm/params
{
  key parameter_id    as ParameterId,
      value           as Value,
      description     as Description
}
