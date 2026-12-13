unit OrderByButtonUnit;

interface

uses
    System.Classes
  , System.SysUtils
  , FMX.StdCtrls
  , FMX.Memo
  ;

type
  TOrderByDirection = (odNone, odAsc, odDesc, odRemove);

  TOrderByButton = class (TButton)
  strict private
    FFieldName: String;
    FOrderByMemoRef: TMemo;
    FOrderByDirection: TOrderByDirection;

    procedure DoOnClick(Sender: TObject);
  public
    constructor Create(Owner: TComponent); reintroduce;

    property Field: String write FFieldName;
    property OrderByMemoRef: TMemo write FOrderByMemoRef;
    property OrderByDirection: TOrderByDirection write FOrderByDirection;
  end;

implementation

{ TOrderByButton }

constructor TOrderByButton.Create(Owner: TComponent);
begin
  inherited;

  FFieldName := '';
  FOrderByMemoRef := nil;
  FOrderByDirection := odNone;

  OnClick := DoOnClick;
end;

procedure TOrderByButton.DoOnClick(Sender: TObject);

  function _DeleteSubStr(const ASubStr: String; var AStr: String): Boolean;
  var
    Parts: TArray<String>;
    Part: String;
    SubStr: String;
    Str: String;
  begin
    Result := false;
    Str := AStr;
    AStr := '';

    Str := StringReplace(Str, ', ', ',', [rfReplaceAll, rfIgnoreCase]);

    SubStr := Trim(ASubStr);
    Parts := Str.Split([',']);
    for Part in Parts do
    begin
      if Trim(Part) = SubStr then
        Result := true
      else
      begin
        if AStr.Length = 0 then
          AStr := Concat(Part)
        else
          AStr := Concat(AStr, ', ', Part);
      end;
    end;
  end;

  function _FindSubStr(const ASubStr: String; const AStr: String): Boolean;
  var
    Parts: TArray<String>;
    Part: String;
    SubStr: String;
    Str: String;
  begin
    Result := false;
    Str := AStr;

    SubStr := Trim(ASubStr);
    Parts := Str.Split([',']);
    for Part in Parts do
    begin
      if Trim(Part) = SubStr then
        Exit(true);
    end;
  end;

var
  OrderBySection: String;
begin
  if not Assigned(FOrderByMemoRef) then
    raise Exception.Create('FOrderByMemoRef is nil');

  if FFieldName.IsEmpty then
    raise Exception.Create('FFieldName is empty');

  if FOrderByDirection = odNone then
    raise Exception.Create('FOrderByDirection is odNone');

  try
    OrderBySection := Trim(FOrderByMemoRef.Text);

    if FOrderByDirection = odRemove then
    begin
      if _DeleteSubStr(Concat(FFieldName, ' asc'), OrderBySection) then
        Exit;
      if _DeleteSubStr(Concat(FFieldName, ' desc'), OrderBySection) then
        Exit;
    end
    else
    begin
      if _FindSubStr(Concat(FFieldName, ' asc'), OrderBySection) then
        Exit;
      if _FindSubStr(Concat(FFieldName, ' desc'), OrderBySection) then
        Exit;

      if OrderBySection.IsEmpty then
        OrderBySection := OrderBySection + FFieldName
      else
        OrderBySection := OrderBySection + ', ' + FFieldName;

      case FOrderByDirection of
        odAsc: OrderBySection := OrderBySection + ' asc';
        odDesc: OrderBySection := OrderBySection + ' desc';
      end;
    end;
  finally
    FOrderByMemoRef.Text := OrderBySection;
  end;
end;

end.
