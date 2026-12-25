unit DataFormUnit;

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes, System.Variants,
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Graphics, FMX.Memo.Types, System.Rtti,
  FMX.Grid.Style, FMX.Grid, FMX.ScrollBox, FMX.Memo, FMX.Objects, FMX.StdCtrls,
  FMX.Controls.Presentation, FMX.Layouts, FMX.Dialogs
  , DBRowUnit
  , DBFieldControlUnit, System.ImageList, FMX.ImgList
  ;

type
  TAcceptedProcRef = reference to procedure;

  TDataForm = class(TForm)
    DBFieldsLayout: TLayout;
    DBFieldsScrollBox: TScrollBox;
    DataGridLayout: TLayout;
    SQLLayout: TLayout;
    DDLMemo: TMemo;
    DataStringGrid: TStringGrid;
    FieldsPanel: TPanel;
    Label1: TLabel;
    LeftLayout: TLayout;
    NavigationLayout: TLayout;
    RefreshSpeedButton: TSpeedButton;
    RefreshSpeedButtonImage: TImage;
    UpdateRowSpeedButton: TSpeedButton;
    UpdateRowSpeedButtonImage: TImage;
    FunctionsLayout: TLayout;
    DuplicateSpeedButton: TSpeedButton;
    AddSpeedButton: TSpeedButton;
    DuplicateSpeedButtonImage: TImage;
    AddSpeedButtonImage: TImage;
    DeleteSpeedButton: TSpeedButton;
    DeleteSpeedButtonImage: TImage;
    VerticalSplitter: TSplitter;
    HorizontalSplitter: TSplitter;
    AcceptSpeedButton: TSpeedButton;
    CancelSpeedButton: TSpeedButton;
    AcceptSpeedButtonImage: TImage;
    CancelSpeedButtonImage: TImage;
    AcceptLayout: TLayout;
    OrderByMemo: TMemo;
    DDLLabel: TLabel;
    OrderByLabel: TLabel;
    OrderBySpeedButton: TSpeedButton;
    OrderByButtonLayout: TLayout;
    SetOrderBySectionSpeedButtonImage: TImage;
    ClearOrderBySpeedButton: TSpeedButton;
    ClearOrderByMemoSpeedImage: TImage;
    OrderByLayout: TLayout;
    Layout1: TLayout;
    WhereLabel: TLabel;
    WhereMemo: TMemo;
    WhereButtonsLayout: TLayout;
    SetWhereSectionSpeedButton: TSpeedButton;
    ClearWhereMemoSpeedButton: TSpeedButton;
    ClearWhereMemoImage: TImage;
    SetWhereSectionImage: TImage;
    UpdateTableSpeedButton: TSpeedButton;
    UpdateTableSpeedButtonImage: TImage;
    procedure DataStringGridCellClick(const Column: TColumn;
      const Row: Integer);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormDestroy(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure RefreshSpeedButtonClick(Sender: TObject);
    procedure UpdateRowSpeedButtonClick(Sender: TObject);
    procedure DuplicateSpeedButtonClick(Sender: TObject);
    procedure AddSpeedButtonClick(Sender: TObject);
    procedure DeleteSpeedButtonClick(Sender: TObject);
    procedure AcceptSpeedButtonClick(Sender: TObject);
    procedure CancelSpeedButtonClick(Sender: TObject);
    procedure OrderBySpeedButtonClick(Sender: TObject);
    procedure ClearOrderBySpeedButtonClick(Sender: TObject);
    procedure SetWhereSectionSpeedButtonClick(Sender: TObject);
    procedure ClearWhereMemoSpeedButtonClick(Sender: TObject);
    procedure UpdateTableSpeedButtonClick(Sender: TObject);
  private
    FDBFieldControlRegistry: TDBFieldControlRegistry;
    FDBRowList: TDBRowList;
    FCurrentRowIndex: Integer;
    FAcceptedProc: TAcceptedProcRef;
    FWhereTableLink: String;
    FWhereSection: String;
    FOrderBySection: String;
    // Технический столбец - выполняет роль кнопки сохранения
    FSaveCurrentRowCol: TColumn;
    // Технический столбец - содержит hash строки
    FHashCol: TColumn;
    // Технический столбец - содержит hash строки
    FCalcHashCol: TColumn;

    // Проходит по контролам строки и собирает секцию для sql-инструкции update
    procedure UpdateCurrentRow;
    // Проходит по полям грида одной строки и обновляет значения
    // в TDBField для строки TDBRow
    procedure RefreshDBFieldsValues(
      const AStringGrid: TStringGrid;
      const ARow: Integer);

    procedure ClearContent;
    function InsertIntoTable(
      const ATableName: String;
      const AFieldList: String;
      const AValueList: String): Boolean;
    procedure CollectFieldList(
      var AFieldList: String;
      var AValueList: String;
      const ACollectValues: Boolean);

    function CollectPrimaryKeys: String;
    function FormatDBFieldString(
      const ADBField: TDBField;
      const AText: String;
      const ASplitter: String): String;

    function CheckFields: Boolean;

    function DecDataStringGridRowIndex: Integer;

    procedure DoDrawSaveCellBackground(
      Sender: TObject; const Canvas: TCanvas; const Column: TColumn;
      const Bounds: TRectF;
      const Row: Integer; const Value: TValue; const State: TGridDrawStates);
  public
    constructor Create(AOwner: TComponent; AName: String); reintroduce;

    procedure PrepareTable(const ATableName: String);
    procedure RefreshContent(
      const ATableName: String;
      const AWhereTableLink: String;
      const AWhereSection: String;
      const AOrderBySection: String);
    procedure FillDBFieldControls(const ARowIndex: Integer);
    procedure DoInsert;
    property DBRowList: TDBRowList read FDBRowList write FDBRowList;
  end;

implementation

{$R *.fmx}

uses
    FMX.DialogService
  , DBAccessUnit
  , ParamsExtUnit
  , DataConnectorUnit
  , DBExceptionContainerUnit
  , FMX.DialogUnit
  , FMX.FormLayoutXMLUnit
  , CommonUnit
  , ConstantsUnit
  , CryptoUtils
  , DebugUnit
  ;

function FindDataForm(const ATableName: String): TDataForm;
var
  DataForm: TDataForm;
  Form: TCommonCustomForm;
  i: Integer;
begin
  Result := nil;

  i := Screen.FormCount;
  while i > 0 do
  begin
    Dec(i);

    Form := Screen.Forms[i];
    if Form is TDataForm then
      DataForm := Form as TDataForm
    else
      Continue;

    if DataForm.Caption = ATableName then
      Exit(DataForm);
  end;

//  raise Exception.CreateFmt('DataForm "%s" not found', [ATableName]);
end;

{ TDataForm }

procedure TDataForm.CancelSpeedButtonClick(Sender: TObject);
begin
  FAcceptedProc := nil;

  AcceptLayout.Visible := false;

  RefreshSpeedButton.Enabled := true;
//  UpdateTableSpeedButton.Enabled := true; // asd
  UpdateRowSpeedButton.Enabled := true;
  DuplicateSpeedButton.Enabled := true;
  AddSpeedButton.Enabled := true;
  DeleteSpeedButton.Enabled := true;
end;

procedure TDataForm.ClearContent;
begin
  ClearScrollBoxContent(DBFieldsScrollBox);
end;

procedure TDataForm.ClearOrderBySpeedButtonClick(Sender: TObject);
begin
  OrderByMemo.Text := '';
end;

procedure TDataForm.ClearWhereMemoSpeedButtonClick(Sender: TObject);
begin
  WhereMemo.Lines.Clear;
end;

procedure TDataForm.RefreshContent(
  const ATableName: String;
  const AWhereTableLink: String;
  const AWhereSection: String;
  const AOrderBySection: String);

  function _GetColByHeader(
    const ADataStringGrid: TStringGrid; const AFiledName: String): Integer;
  var
    i: Integer;
  begin
    Result := 0;

    i := ADataStringGrid.ColumnCount;
    while i > 0 do
    begin
      Dec(i);

      if ADataStringGrid.Columns[i].Header = AFiledName then
        Exit(i);
    end;
  end;

var
  ParamsIn: TParamsExt;
  ParamsOut: TParamsExt;
  DBRow: TDBRow;
  DBField: TDBField;
  Col, Row: Integer;
  WhereSection: String;
  OrderBySection: String;
  FieldValue: String;
  VScrollBarValue: Double;
  HashString: String;
begin
  VScrollBarValue := 0;
  if Assigned(DataStringGrid.VScrollBar) then
    VScrollBarValue := DataStringGrid.VScrollBar.Value;

  FWhereTableLink := AWhereTableLink;
  WhereSection := FWhereTableLink;
  FWhereSection := AWhereSection;

  if not FWhereSection.IsEmpty then
  begin
    if not WhereSection.IsEmpty then
      WhereSection := Concat(WhereSection, ' and ');
    WhereSection := Concat(WhereSection, '(',  FWhereSection, ')');
  end;

  FOrderBySection := AOrderBySection;
  if not AOrderBySection.IsEmpty then
    OrderBySection := 'order by ' + AOrderBySection;

  DBRowList.Clear;

  DataStringGrid.BeginUpdate;
  try
    DataStringGrid.RowCount := 0;
  finally
    DataStringGrid.EndUpdate;
  end;

  ParamsIn := TParamsExt.Create;
  ParamsOut := TParamsExt.Create;
  try
    ParamsIn.Add(ATableName, 'table_name');
    ParamsIn.AddAsRef(FDBRowList, 'DBRowList');
    ParamsIn.Add(WhereSection, 'where');
    ParamsIn.Add(OrderBySection, 'order_by');

    TDBAccess.DBAParamsFunc(TDBAccess.SelectFromTable, ParamsIn, ParamsOut);
  finally
    FreeAndNil(ParamsOut);
    FreeAndNil(ParamsIn);
  end;

  for DBRow in FDBRowList do
  begin
    HashString := '';
    DataStringGrid.RowCount := DataStringGrid.RowCount + 1;
    Row := DataStringGrid.RowCount - 1;
    for DBField in DBRow do
    begin
      Col := _GetColByHeader(DataStringGrid, DBField.FieldName);
      FieldValue := DBField.FieldValue;
      DataStringGrid.Cells[Col, Row] := FieldValue;

      HashString := HashString + FieldValue;
    end;

    DataStringGrid.Cells[FSaveCurrentRowCol.Index, Row] := 'Save this row';
    DataStringGrid.Cells[FHashCol.Index, Row] :=
      TCryptoUtils.GetStringHash(HashString);
  end;

  if VScrollBarValue > 0 then
    DataStringGrid.ScrollTo(0, VScrollBarValue);
end;

procedure TDataForm.FillDBFieldControls(const ARowIndex: Integer);
var
  DBRow: TDBRow;
  DBField: TDBField;
  DBFieldControl: TDBFieldControl;
begin
  if FDBRowList.Count = 0 then
    Exit;

  if (ARowIndex < 0) or (ARowIndex > FDBRowList.Count - 1) then
    Exit;

  DBRow := FDBRowList[ARowIndex];

  for DBField in DBRow do
  begin
    DBFieldControl := FDBFieldControlRegistry.FindControlByField(DBField);
    DBFieldControl.Memo.Text := DBField.FieldValue;
  end;
end;

procedure TDataForm.DoInsert;
var
  FieldListText: String;
  ValueListText: String;
  NotNullCheking: Boolean;
begin
  NotNullCheking := true;
  FDBFieldControlRegistry.ForwardEnumerator(
    procedure (const AObject: TDBFieldControl; var ABreak: Boolean)
    begin
      if AObject.DBFieldRef.IsNotNull then
        if AObject.Memo.Text.Length = 0 then
        begin
          NotNullCheking := false;

          ABreak := true;
        end;
    end
  );

  if not NotNullCheking then
  begin
    TDialog.ShowMessage('Fields with the "not null" attribute must be filled in');

    Exit;
  end;

  CollectFieldList(FieldListText, ValueListText, true);
  if InsertIntoTable(Caption, FieldListText, ValueListText) then
  begin
    RefreshContent(Caption, '', '', '');

    DataStringGrid.Row := FCurrentRowIndex;
    FillDBFieldControls(FCurrentRowIndex);

    CancelSpeedButtonClick(nil);
  end;
end;

procedure TDataForm.RefreshSpeedButtonClick(Sender: TObject);
begin
  RefreshContent(Caption, '', '', '');
end;

procedure TDataForm.SetWhereSectionSpeedButtonClick(Sender: TObject);
var
  WhereSection: String;
begin
  WhereSection := Trim(WhereMemo.Text);
  RefreshContent(Caption, FWhereTableLink, WhereSection, FOrderBySection);
end;

procedure TDataForm.OrderBySpeedButtonClick(Sender: TObject);
var
  OrderBySection: String;
begin
  OrderBySection := Trim(OrderByMemo.Text);
  RefreshContent(Caption, FWhereTableLink, FWhereSection, OrderBySection);
end;

procedure TDataForm.PrepareTable(const ATableName: String);

  procedure _AddCol(const ADataStringGrid: TStringGrid; const AHeader: String);
  var
    Col: TColumn;
  begin
    Col := TStringColumn.Create(DataStringGrid);
    Col.Header := AHeader;
    DataStringGrid.AddObject(Col);
  end;

  procedure _AddSaveCol(const ADataStringGrid: TStringGrid);
  var
    Col: TColumn;
  begin
    Col := TStringColumn.Create(DataStringGrid);
    Col.Header := SAVE_COLUMN_NAME;
    Col.ReadOnly := true;

    DataStringGrid.AddObject(Col);
    DataStringGrid.OnDrawColumnBackground := DoDrawSaveCellBackground;

    FSaveCurrentRowCol := Col;
  end;

  procedure _AddHashCol(const ADataStringGrid: TStringGrid);
  var
    Col: TColumn;
  begin
    Col := TStringColumn.Create(DataStringGrid);
    Col.Header := HASH_COLUMN_NAME;
    Col.ReadOnly := true;

    DataStringGrid.AddObject(Col);

    FHashCol := Col;
  end;

  procedure _AddCalcHashCol(const ADataStringGrid: TStringGrid);
  var
    Col: TColumn;
  begin
    Col := TStringColumn.Create(DataStringGrid);
    Col.Header := HASH_COLUMN_NAME;
    Col.ReadOnly := true;

    DataStringGrid.AddObject(Col);

    FCalcHashCol := Col;
  end;

var
  ParamsIn: TParamsExt;
  ParamsOut: TParamsExt;
  DDLString: String;
  DBField: TDBField;
  DBFieldControl: TDBFieldControl;
begin
  ClearContent;

  if Assigned(FDBRowList) then
    FreeAndNil(FDBRowList);

  FDBRowList := TDBRowList.Create;

  Caption := ATableName;

  ParamsIn := TParamsExt.Create;
  ParamsOut := TParamsExt.Create;
  try
    ParamsIn.Add(ATableName, 'table_name');

    TDBAccess.DBAParamsFunc(TDBAccess.GetDDLForTable, ParamsIn, ParamsOut);
    DDLString := ParamsOut.AsStringByIdent['DDLString'];

    FDBRowList.CreateDDLRowPattern(DDLString);

    DDLMemo.Text := DDLString;
  finally
    FreeAndNil(ParamsOut);
    FreeAndNil(ParamsIn);
  end;

  DBFieldsScrollBox.BeginUpdate;
  try
    for DBField in FDBRowList.DDLRowPattern do
    begin
      DBFieldControl := TDBFieldControl.Create(
        FDBFieldControlRegistry,
        DBFieldsScrollBox, DBField,
        OrderByMemo);
      DBFieldControl.Align := TAlignLayout.Bottom;

      _AddCol(DataStringGrid, DBField.FieldName);
    end;
  finally
    FDBFieldControlRegistry.ForwardEnumerator(
      procedure (const AObject: TDBFieldControl; var ABreak: Boolean)
      begin
        AObject.Align := TAlignLayout.Top;
      end
    );
    DBFieldsScrollBox.EndUpdate;
  end;

  _AddSaveCol(DataStringGrid);
  _AddHashCol(DataStringGrid);
  _AddCalcHashCol(DataStringGrid);

  RefreshContent(ATableName, '', '', '');
end;

procedure TDataForm.DeleteSpeedButtonClick(Sender: TObject);
var
  ForeignKeyTableObjList: TForeignKeyTableObjList;
  ForeignKeyTableObj: TForeignKeyTableObj;
  ForeignKey: TForeignKey;
  References: String;
  IdFieldText: String;
  WhereSection: String;
  ParamsIn: TParamsExt;
  IsCanceled: Boolean;
  HasCascadDelete: Boolean;
begin
  // --- Находим кто смотрит на эту форму ---

  References := '';
  ForeignKeyTableObjList := TForeignKeyTableObjList.Create;
  try
    TDataConnector.GetForeignKeys(Caption, ForeignKeyTableObjList);

    HasCascadDelete := false;
    for ForeignKeyTableObj in ForeignKeyTableObjList do
    begin
      for ForeignKey in ForeignKeyTableObj.ForeignKeyObjList do
      begin
        if ForeignKey.HasDeleteCascade then
          HasCascadDelete := true;
        References :=
          Concat(
            References,
            ForeignKeyTableObj.TableName,
            '.',
            ForeignKey.FieldReference,
            #10);
      end;
    end;
  finally
    FreeAndNil(ForeignKeyTableObjList);
  end;

  IsCanceled := false;
  if References.Length > 0 then
  begin
    if HasCascadDelete then
    begin
      References :=
        Concat(
          'Please note!', #10, #10,
          'This table has child records:', #10,
          References, #10,
          'Cascade delete will be applied');

      TDialog.Confirm(References,
        procedure(Confirmed: Boolean)
        begin
          if not Confirmed then
          begin
            IsCanceled := true
          end;
        end);
    end
    else
    begin
      References :=
        Concat(
          'Please note!', #10, #10,
          'This table has child records:', #10,
          References, #10,
          'Please delete the child records first and then repeat the action.');

      TDialog.ShowMessage(References);
    end;
  end;

  if IsCanceled then
    Exit;

  IdFieldText := CollectPrimaryKeys;
  WhereSection := Format('%s', [IdFieldText]);

  ParamsIn := TParamsExt.Create;
  try
    ParamsIn.Add(Caption, 'table_name');
    ParamsIn.Add(WhereSection, 'where_section');

    try
      TDBAccess.DBAParamsFunc(TDBAccess.DeleteFromTable, ParamsIn, nil);
    except
      on e: TDBExceptionContainer do
      begin
//        if e.Kind.ToString = 'ekUKViolated' then
//          ShowMessage(Concat('Violation of uniqueness', ' -> ', e.Message))
//        else
        if e.Kind.ToString = 'ekFKViolated' then
          ShowMessage(Concat('Violation of foreign key', ' -> ', e.Message));
      end;
    end;
  finally
    FreeAndNil(ParamsIn);
  end;

  RefreshContent(Caption, FWhereTableLink, FWhereSection, FOrderBySection);

  DataStringGrid.Row := DecDataStringGridRowIndex;
  FillDBFieldControls(FCurrentRowIndex);
end;

function TDataForm.InsertIntoTable(
  const ATableName: String;
  const AFieldList: String;
  const AValueList: String): Boolean;
var
  ParamsIn: TParamsExt;
begin
  Result := false;

  ParamsIn := TParamsExt.Create;
  try
    ParamsIn.Add(ATableName, 'table_name');
    ParamsIn.Add(AFieldList, 'filed_list');
    ParamsIn.Add(AValueList, 'value_list');
    try
      TDBAccess.DBAParamsFunc(TDBAccess.InsertIntoTable, ParamsIn, nil);

      Result := true;
    except
      on e: TDBExceptionContainer do
      begin
        if e.Kind.ToString = 'ekUKViolated' then
          ShowMessage(Concat('Violation of uniqueness', ' -> ', e.Message))
        else
        if e.Kind.ToString = 'ekFKViolated' then
          ShowMessage(Concat('Violation of foreign key', ' -> ', e.Message));
      end;
    end;
  finally
    FreeAndNil(ParamsIn);
  end;
end;

procedure TDataForm.CollectFieldList(
  var AFieldList: String;
  var AValueList: String;
  const ACollectValues: Boolean);
var
  IsNotNull: Boolean;
  IsForeignKey: Boolean;
  NotNullWarning: String;
  NullFields: String;
  ForeignKeysWarning: String;
  EmptyForeignKeys: String;
  FieldList: TStringList;
  ValueList: TStringList;
  FieldString: String;
  ValueString: String;
  MemoText: String;
  FieldListText: String;
  ValueListText: String;
  FieldValue: String;
begin
  AFieldList := '';
  AValueList := '';

  NullFields := '';
  NotNullWarning :=
    'Fields marked with the NOT NULL attribute cannot be empty';

  EmptyForeignKeys := '';
  ForeignKeysWarning :=
    'The fields are foreign keys and must be populated' + #10 +
    'Otherwise, the relationship between the tables for this record will be broken';

  FieldList := TStringList.Create;
  ValueList := TStringList.Create;
  try
    FDBFieldControlRegistry.ForwardEnumerator(
      procedure (const AObject: TDBFieldControl; var ABreak: Boolean)
      var
        DBField: TDBField;
      begin
        DBField := AObject.DBFieldRef;
        MemoText := AObject.Memo.Text;
        if DBField.IsAutoIncrement then
        begin
          Exit;
        end
        else
        begin
          FieldString := Format('%s,', [DBField.FieldName]);
          FieldList.Add(FieldString);

          FieldValue := '';
          if ACollectValues then
            FieldValue := MemoText;

          if DBField.FieldType.ToLower = FIELD_TYPE_TEXT then
            ValueString :=
              Format('%s,', [QuotedStr(FieldValue)])
          else
            ValueString :=
              Format('%s,', [FieldValue]);

          ValueList.Add(ValueString);

          IsNotNull := DBField.IsForeignKey;
          IsForeignKey := DBField.IsForeignKey;
          if IsNotNull then
            if AObject.Memo.Text.IsEmpty then
            begin
              NullFields := NullFields + #10 + DBField.FieldName;
            end;
          if IsForeignKey then
            if AObject.Memo.Text.IsEmpty then
            begin
              EmptyForeignKeys := EmptyForeignKeys + #10 + DBField.FieldName;
            end;
        end;
      end
    );

    if not NullFields.IsEmpty then
    begin
      ShowMessage(NotNullWarning + #10 + NullFields);

      Exit;
    end;

    if not EmptyForeignKeys.IsEmpty then
    begin
      ShowMessage(ForeignKeysWarning + #10 + EmptyForeignKeys);

      Exit;
    end;

    FieldListText := Trim(FieldList.Text);
    FieldListText := Copy(FieldListText, 1, Length(FieldListText) - 1);

    ValueListText := Trim(ValueList.Text);
    ValueListText := Copy(ValueListText, 1, Length(ValueListText) - 1);

    AFieldList := FieldListText;
    AValueList := ValueListText;
  finally
    FreeAndNil(ValueList);
    FreeAndNil(FieldList);
  end;
end;

function TDataForm.CollectPrimaryKeys: String;
var
  PrimaryKeys: String;
begin
  Result := '';

  FDBFieldControlRegistry.ForwardEnumerator(
    procedure (const AObject: TDBFieldControl; var ABreak: Boolean)
    var
      DBField: TDBField;
      MemoText: String;
    begin
      DBField := AObject.DBFieldRef;
      MemoText := AObject.Memo.Text;
      if DBField.IsPrimaryKey then
      begin
        if PrimaryKeys.Length = 0 then
          PrimaryKeys :=
            FormatDBFieldString(DBField, MemoText, '')
        else
          PrimaryKeys :=
            Concat(PrimaryKeys, ' and ', FormatDBFieldString(DBField, MemoText, ''));
      end;
    end
  );

  Result := PrimaryKeys;
end;

function TDataForm.CheckFields: Boolean;
var
  IsNotNull: Boolean;
  IsForeignKey: Boolean;
  NotNullWarning: String;
  NullFields: String;
  ForeignKeysWarning: String;
  EmptyForeignKeys: String;
begin
  Result := false;

  NullFields := '';
  NotNullWarning :=
    'Fields marked with the NOT NULL attribute cannot be empty';

  EmptyForeignKeys := '';
  ForeignKeysWarning :=
    'The fields are foreign keys and must be populated' + #10 +
    'Otherwise, the relationship between the tables for this record will be broken';

  FDBFieldControlRegistry.ForwardEnumerator(
    procedure (const AObject: TDBFieldControl; var ABreak: Boolean)
    var
      DBField: TDBField;
    begin
      DBField := AObject.DBFieldRef;

      IsNotNull := DBField.IsNotNull;
      IsForeignKey := DBField.IsForeignKey;
      if IsNotNull then
        if AObject.Memo.Text.IsEmpty then
        begin
          NullFields := NullFields + #10 + DBField.FieldName;
        end;
      if IsForeignKey then
        if AObject.Memo.Text.IsEmpty then
        begin
          EmptyForeignKeys := EmptyForeignKeys + #10 + DBField.FieldName;
        end;
    end
  );

  if not NullFields.IsEmpty then
  begin
    ShowMessage(NotNullWarning + #10 + NullFields);

    Exit;
  end;

  if not EmptyForeignKeys.IsEmpty then
  begin
    ShowMessage(ForeignKeysWarning + #10 + EmptyForeignKeys);

    Exit;
  end;

  Result := true;
end;

function TDataForm.DecDataStringGridRowIndex: Integer;
begin
  if DataStringGrid.RowCount = 0 then
    FCurrentRowIndex := -1
  else
    Dec(FCurrentRowIndex);
  Result := FCurrentRowIndex;
end;

procedure TDataForm.RefreshDBFieldsValues(
  const AStringGrid: TStringGrid;
  const ARow: Integer);
var
  Value: String;
  Col: Integer;
  ColName: String;
  DBRow: TDBRow;
  DBField: TDBField;
begin
  DBRow := FDBRowList[ARow];
  for Col := 0 to Pred(AStringGrid.ColumnCount) do
  begin
    ColName := AStringGrid.Columns[Col].Header;
    Value := AStringGrid.Cells[Col, ARow];

    try
      DBField := DBRow.Field[ColName];
      DBField.FieldValue := Value;
    except
      on e: EFieldNotFoundException do
      begin
        // just silence
      end;
    end;
  end;
end;

procedure TDataForm.DoDrawSaveCellBackground(
  Sender: TObject; const Canvas: TCanvas; const Column: TColumn;
  const Bounds: TRectF;
  const Row: Integer; const Value: TValue; const State: TGridDrawStates);
begin
  if Column <> FSaveCurrentRowCol then
    Exit;

  Canvas.Fill.Color := $FFD6F0FF;
  Canvas.FillRect(Bounds, 0, 0, [], 1);
end;

function TDataForm.FormatDBFieldString(
  const ADBField: TDBField;
  const AText: String;
  const ASplitter: String): String;
var
  Text: String;
begin
  Text := AText;
  if ADBField.FieldType.ToLower = FIELD_TYPE_TEXT then
    Text := QuotedStr(Text);

  Result := Format('%s = %s%s', [ADBField.FieldName, Text, ASplitter]);
end;

procedure TDataForm.DuplicateSpeedButtonClick(Sender: TObject);
var
  FieldListText: String;
  ValueListText: String;
begin
  CollectFieldList(FieldListText, ValueListText, true);
  InsertIntoTable(Caption, FieldListText, ValueListText);

  RefreshContent(Caption, FWhereTableLink, FWhereSection, FOrderBySection);

  DataStringGrid.Row := FCurrentRowIndex;
  FillDBFieldControls(FCurrentRowIndex);
end;

procedure TDataForm.AcceptSpeedButtonClick(Sender: TObject);
begin
  if Assigned(FAcceptedProc) then
    FAcceptedProc;

  RefreshSpeedButton.Enabled := true;
//  UpdateTableSpeedButton.Enabled := true; //asd
  UpdateRowSpeedButton.Enabled := true;
  DuplicateSpeedButton.Enabled := true;
  AddSpeedButton.Enabled := true;
  DeleteSpeedButton.Enabled := true;
end;

procedure TDataForm.AddSpeedButtonClick(Sender: TObject);
begin
  RefreshSpeedButton.Enabled := false;
//  UpdateTableSpeedButton.Enabled := false; //asd
  UpdateRowSpeedButton.Enabled := false;
  DuplicateSpeedButton.Enabled := false;
  AddSpeedButton.Enabled := false;
  DeleteSpeedButton.Enabled := false;

  // Установим дефолтные значения по паттерну
  FDBFieldControlRegistry.ForwardEnumerator(
    procedure (const AObject: TDBFieldControl; var ABreak: Boolean)
    var
      DBField: TDBField;
    begin
      DBField := FDBRowList.DDLRowPattern.Field[AObject.DBFieldRef.FieldName];
      AObject.Memo.Text := DBField.Default;
    end
  );

  FAcceptedProc := DoInsert;

  AcceptLayout.Visible := true;
end;

procedure TDataForm.UpdateCurrentRow;
var
  FieldList: TStringList;
  FieldString: String;
  MemoText: String;
  FieldListText: String;
  WhereSection: String;
  IdFieldText: String;
  ParamsIn: TParamsExt;
begin
  if not CheckFields then
    Exit;

  IdFieldText := CollectPrimaryKeys;
  if IdFieldText.IsEmpty then
    raise Exception.Create('List of primary keys is empty');

  FieldList := TStringList.Create;
  try
    FDBFieldControlRegistry.ForwardEnumerator(
      procedure (const AObject: TDBFieldControl; var ABreak: Boolean)
      var
        DBField: TDBField;
      begin
        DBField := AObject.DBFieldRef;
        MemoText := AObject.Memo.Text;

        FieldString := FormatDBFieldString(DBField, MemoText, ', ');
        FieldList.Add(FieldString);
      end
    );

    FieldListText := Trim(FieldList.Text);
    FieldListText := Copy(FieldListText, 1, Length(FieldListText) - 1);

    WhereSection := Format('%s', [IdFieldText]);

    ParamsIn := TParamsExt.Create;
    try
      ParamsIn.Add(Caption, 'table_name');
      ParamsIn.Add(FieldListText, 'filed_list');
      ParamsIn.Add(WhereSection, 'where_section');

      try
        TDBAccess.DBAParamsFunc(TDBAccess.UpdateTable, ParamsIn, nil);
      except
        on e: TDBExceptionContainer do
        begin
          if e.Kind.ToString = 'ekUKViolated' then
            ShowMessage(Concat('Violation of uniqueness', ' -> ', e.Message));
        end;
      end;
    finally
      FreeAndNil(ParamsIn);
    end;
  finally
    FreeAndNil(FieldList);
  end;
end;

procedure TDataForm.UpdateRowSpeedButtonClick(Sender: TObject);
begin
  UpdateCurrentRow;

  RefreshContent(Caption, FWhereTableLink, FWhereSection, FOrderBySection);

  DataStringGrid.Row := FCurrentRowIndex;
  FillDBFieldControls(FCurrentRowIndex);
end;

procedure TDataForm.UpdateTableSpeedButtonClick(Sender: TObject);
var
  Col, Row: Integer;
  CurrentHashString: String;
  HashString: String;
begin
  DataStringGrid.EditorMode := false;

  for Row := 0 to Pred(DataStringGrid.RowCount) do
  begin
    HashString := '';

    for Col := 0 to Pred(DataStringGrid.ColumnCount) do
    begin
      if DataStringGrid.ColumnByIndex(Col) = FSaveCurrentRowCol then
        Continue;

      if DataStringGrid.ColumnByIndex(Col) = FCalcHashCol then
        Continue;

      if DataStringGrid.ColumnByIndex(Col) = FHashCol then
      begin
        CurrentHashString := DataStringGrid.Cells[Col, Row];

        Continue;
      end;

      HashString := HashString + DataStringGrid.Cells[Col, Row];
    end;

    HashString := TCryptoUtils.GetStringHash(HashString);
    DataStringGrid.Cells[FCalcHashCol.Index, Row] := HashString;

    if CurrentHashString <> HashString then
    begin
      RefreshDBFieldsValues(DataStringGrid, Row);
      FillDBFieldControls(Row);
      UpdateCurrentRow;
    end;
  end;

//  RefreshContent(Caption, FWhereTableLink, FWhereSection, FOrderBySection);

  DataStringGrid.Row := FCurrentRowIndex;
  FillDBFieldControls(FCurrentRowIndex);
end;

procedure TDataForm.DataStringGridCellClick(const Column: TColumn;
  const Row: Integer);
var
  DBRow: TDBRow;
  DBField: TDBField;
  DBFieldControl: TDBFieldControl;
  WhereSection: String;
  ForeignKeyDBField: TDBField;
  FieldValue: String;
  TableName: String;
  ForeignKeyTableObjList: TForeignKeyTableObjList;
  ForeignKeyTableObj: TForeignKeyTableObj;
  ForeignKey: TForeignKey;
  DataForm: TDataForm;
  RowIndex: Integer;
  ColHeader: String;
begin
  RowIndex := Row;

  ColHeader := Column.Header;
  if Column = FSaveCurrentRowCol then
  begin
    RefreshDBFieldsValues(DataStringGrid, RowIndex);
    UpdateRowSpeedButtonClick(nil);

    Exit;
  end;

  FCurrentRowIndex := Row;

  DBRow := FDBRowList[FCurrentRowIndex];

  FillDBFieldControls(FCurrentRowIndex);

  // --- Находим кто смотрит на эту форму ---

  ForeignKeyTableObjList := TForeignKeyTableObjList.Create;
  try
    TDataConnector.GetForeignKeys(Caption, ForeignKeyTableObjList);

    for ForeignKeyTableObj in ForeignKeyTableObjList do
    begin
      //WhereSection := 'where ';
      WhereSection := '';
      for ForeignKey in ForeignKeyTableObj.ForeignKeyObjList do
      begin
        ForeignKeyDBField := DBRow.Field[ForeignKey.FieldReference];
        FieldValue := ForeignKeyDBField.FieldValue;
        if ForeignKeyDBField.FieldType.ToLower = FIELD_TYPE_TEXT then
          FieldValue := QuotedStr(FieldValue);

        WhereSection := WhereSection +
          Format('%s = %s and ', [ForeignKey.FieldName, FieldValue]);
      end;

      WhereSection := Trim(WhereSection);
      WhereSection := Copy(WhereSection, 1, Length(WhereSection) - Length('and'));

      TableName := ForeignKeyTableObj.TableName;
      DataForm := FindDataForm(TableName);
      if Assigned(DataForm) then
        DataForm.RefreshContent(TableName, WhereSection, FWhereSection, FOrderBySection);
    end;
  finally
    FreeAndNil(ForeignKeyTableObjList);
  end;

  // --- Находим на кого смотрит эта форма ---

  ForeignKeyTableObjList := TForeignKeyTableObjList.Create;
  try
    for DBField in FDBRowList.DDLRowPattern do
    begin
      if DBField.IsForeignKey then
      begin
        // Собираем таблицы с внешними ключами
        ForeignKeyTableObj :=
          ForeignKeyTableObjList.ForeignKeyTableObj[DBField.TableReference];
        if not Assigned(ForeignKeyTableObj) then
        begin
          ForeignKeyTableObj := TForeignKeyTableObj.Create(DBField.TableReference);
          ForeignKeyTableObjList.Add(ForeignKeyTableObj);
        end;
        ForeignKey := TForeignKey.Create;
        ForeignKey.CopyFrom(DBField);
        ForeignKeyTableObj.ForeignKeyObjList.Add(ForeignKey);
      end;
    end;

    for ForeignKeyTableObj in ForeignKeyTableObjList do
    begin
      //WhereSection := 'where ';
      WhereSection := '';

      for ForeignKey in ForeignKeyTableObj.ForeignKeyObjList do
      begin
        ForeignKeyDBField := DBRow.Field[ForeignKey.FieldName];
        FieldValue := ForeignKeyDBField.FieldValue;
        if ForeignKeyDBField.FieldType.ToLower = FIELD_TYPE_TEXT then
          FieldValue := QuotedStr(FieldValue);

        WhereSection := WhereSection +
          Format('%s = %s and ', [ForeignKey.FieldReference, FieldValue]);
      end;

      WhereSection := Trim(WhereSection);
      WhereSection := Copy(WhereSection, 1, Length(WhereSection) - Length('and'));

      TableName := ForeignKeyTableObj.TableName;
      DataForm := FindDataForm(TableName);
      if Assigned(DataForm) then
        DataForm.RefreshContent(TableName, WhereSection, FWhereSection, FOrderBySection);
    end;
  finally
    FreeAndNil(ForeignKeyTableObjList);
  end;
end;

procedure TDataForm.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  Action := TCloseAction.caFree;
end;

constructor TDataForm.Create(AOwner: TComponent; AName: String);
begin
  inherited Create(AOwner);

  FDBFieldControlRegistry := nil;
  FDBRowList := nil;
  FCurrentRowIndex := -1;
  FAcceptedProc := nil;

  Name := AName;

  FWhereTableLink := '';
  FWhereSection := '';
  FOrderBySection := '';

  FSaveCurrentRowCol := nil;
  FHashCol := nil;
  FCalcHashCol := nil;
end;

procedure TDataForm.FormCreate(Sender: TObject);
var
  OrderBySection: String;
begin
  TLayoutHelper.LoadFormLayout(Self, OrderBySection);

  OrderByMemo.Text := OrderBySection;

  FDBRowList := TDBRowList.Create;
  FDBFieldControlRegistry := TDBFieldControlRegistry.Create;

  AcceptLayout.Visible := false;
end;

procedure TDataForm.FormDestroy(Sender: TObject);
begin
  TLayoutHelper.SaveFormLayout(Self, Trim(OrderByMemo.Text));

  FreeAndNil(FDBRowList);
  FreeAndNil(FDBFieldControlRegistry);
end;

end.

