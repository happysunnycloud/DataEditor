unit DBFieldControlUnit;

interface

uses
    System.Classes
  , FMX.Controls
  , FMX.StdCtrls
  , FMX.Memo
  , DBRowUnit
  , ObjectRegistryUnit
  ;

type
  TDBFieldControl = class;
  TRegistry = TObjectRegistry<TDBFieldControl>;

  TDBFieldControlRegistry = class(TRegistry)
  strict private
  public
    constructor Create;
    destructor Destroy; override;

    function FindControlByField(const AFDBField: TDBField): TDBFieldControl;
  end;

  TDBFieldControl = class(TControl)
  strict private
    FRegistryRef: TDBFieldControlRegistry;
    FDBFieldRef: TDBField;
    FLabel: TLabel;
    FMemo: TMemo;
  public
    constructor Create(
      const ARegistryRef: TDBFieldControlRegistry;
      const AOwner: TControl;
      const AFDBField: TDBField;
      const AOrderByMemoRef: TMemo); reintroduce;
    destructor Destroy; override;

    property DBFieldRef: TDBField read FDBFieldRef;
    property Memo: TMemo read FMemo write FMemo;
  end;

implementation

uses
    System.SysUtils
  , FMX.Types
  , FMX.Layouts
  , OrderByButtonUnit

  , DebugUnit
  ;

{ TDBFieldControl }

constructor TDBFieldControl.Create(
  const ARegistryRef: TDBFieldControlRegistry;
  const AOwner: TControl;
  const AFDBField: TDBField;
  const AOrderByMemoRef: TMemo);
var
  ForeignKey: String;
  PrimaryKeyAttribute: String;
  AutoIncrementAttribute: String;
  NotNullAttribute: String;
  UniqueAttribute: String;
  FieldLayout: TLayout;
  Button: TOrderByButton;
begin
  if not Assigned(ARegistryRef) then
    raise Exception.Create('TDBFieldControl.Create -> ARegistryRef is nil');

  if not (AOwner is TControl) then
    raise Exception.Create('TDBFieldControl.Create -> AOwner is not TContol');

  if not Assigned(AFDBField) then
    raise Exception.Create('TDBFieldControl.Create -> AFDBField is nil');

  inherited Create(AOwner);

  FRegistryRef := ARegistryRef;

  FDBFieldRef := AFDBField;

  Parent := AOwner;

  FieldLayout := TLayout.Create(Self);
  FieldLayout.Parent := Self;
  FieldLayout.Height := 30;
  FieldLayout.Align := TAlignLayout.Top;

  Button := TOrderByButton.Create(FieldLayout);
  Button.Field := FDBFieldRef.FieldName;
  Button.Parent := FieldLayout;
  Button.Text := '↑';
  Button.Height := 30;
  Button.Width := 30;
  Button.Align := TAlignLayout.Left;
  Button.OrderByMemoRef := AOrderByMemoRef;
  Button.OrderByDirection := odAsc;

  Button := TOrderByButton.Create(FieldLayout);
  Button.Field := FDBFieldRef.FieldName;
  Button.Parent := FieldLayout;
  Button.Text := '↓';
  Button.Height := 30;
  Button.Width := 30;
  Button.Align := TAlignLayout.Left;
  Button.OrderByMemoRef := AOrderByMemoRef;
  Button.OrderByDirection := odDesc;

  Button := TOrderByButton.Create(FieldLayout);
  Button.Field := FDBFieldRef.FieldName;
  Button.Parent := FieldLayout;
  Button.Text := '-';
  Button.Height := 30;
  Button.Width := 30;
  Button.Align := TAlignLayout.Left;
  Button.Margins.Right := 10;
  Button.OrderByMemoRef := AOrderByMemoRef;
  Button.OrderByDirection := odRemove;

  FLabel := TLabel.Create(FieldLayout);
  FLabel.Parent := FieldLayout;
  FLabel.Height := 30;
  FLabel.Width := 2000;
  FLabel.Align := TAlignLayout.Left;

  ForeignKey := '';
  if FDBFieldRef.IsForeignKey then
    ForeignKey := Format(' is %s ref: %s (%s)',
      [FOREIGN_KEY, FDBFieldRef.TableReference, FDBFieldRef.FieldReference]);

  PrimaryKeyAttribute := '';
  if FDBFieldRef.IsPrimaryKey then
    PrimaryKeyAttribute := Format(' (%s)', [PRIMARY_KEY]);

  AutoIncrementAttribute := '';
  if FDBFieldRef.IsAutoIncrement then
    AutoIncrementAttribute := ' (autoincrement)';

  NotNullAttribute := '';
  if FDBFieldRef.IsNotNull then
    NotNullAttribute := ' (not null)';

  UniqueAttribute := '';
  if FDBFieldRef.IsUnique then
    UniqueAttribute := ' (unique)';

  FLabel.Text :=
    Concat(
      FDBFieldRef.FieldName,
      ' ',
      FDBFieldRef.FieldType,
      PrimaryKeyAttribute,
      AutoIncrementAttribute,
      UniqueAttribute,
      NotNullAttribute,
      ForeignKey);

  FMemo := TMemo.Create(Self);
  FMemo.Parent := Self;
  FMemo.Align := TAlignLayout.Client;
  FMemo.Lines.Text := '';
  FMemo.Enabled := not FDBFieldRef.IsAutoIncrement;

  Width := 200;
  Height := 100;
  if FDBFieldRef.FieldType = FIELD_TYPE_INTEGER then
    Height := FLabel.Height + 25;

  FRegistryRef.RegisterObject(Self);
end;

destructor TDBFieldControl.Destroy;
begin
  FRegistryRef.UnRegisterObject(Self);

  inherited Destroy;
end;

{ TDBFieldControlRegistry }

constructor TDBFieldControlRegistry.Create;
begin
  inherited;
end;

destructor TDBFieldControlRegistry.Destroy;
var
  DBFieldControl: TDBFieldControl;
begin
  while Count > 0 do
  begin
    DBFieldControl := FirstObject;
    FreeAndNil(DBFieldControl);
  end;

  inherited;
end;

function TDBFieldControlRegistry.FindControlByField(
  const AFDBField: TDBField): TDBFieldControl;
var
  DBFieldControl: TDBFieldControl;
begin
  BackwardEnumerator(
    procedure (const AObject: TDBFieldControl; var ABreak: Boolean)
    begin
      if AFDBField.FieldName = AObject.DBFieldRef.FieldName then
      begin
        DBFieldControl := AObject;

        Exit;
      end;
    end
  );

  Result := DBFieldControl;
end;

end.
