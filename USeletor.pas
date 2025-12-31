unit USeletor;

{$MODE DELPHI}
{$H+}

interface

uses
  LCLIntf, LCLType, LMessages, SysUtils, Variants, Classes, Graphics,
  Controls, Forms, Dialogs, DB, BufDataset, DBGrids,
  ExtCtrls, fpHTTPClient;

type
  TImageInfo = class
    ID: Integer;
    URL: string;
  end;

  TImageList = class(TFPList)
  public
    destructor Destroy; override;
    function AddImage(const AID: Integer; const AURL: string): TImageInfo;
    function GetImage(Index: Integer): TImageInfo;
    property Items[Index: Integer]: TImageInfo read GetImage; default;
  end;

  TFrmSeletor = class(TForm)
    ScrollBox1: TScrollBox;
    Shape1: TShape;
    ImageList: TImageList;
    procedure DBCtrlGrid1MouseEnter(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormMouseWheelDown(Sender: TObject; Shift: TShiftState;
      MousePos: TPoint; var Handled: Boolean);
    procedure FormMouseWheelUp(Sender: TObject; Shift: TShiftState;
      MousePos: TPoint; var Handled: Boolean);
    procedure AdicionarImagem(const AID: Integer; const AURL: string);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  private
    FSelectedPicture: TPicture;
    FCarregando: Boolean;
    FUrlImagem: string;
   procedure GetImageByUrl(URL: string; APicture: TPicture);
    procedure SetCarregando(const Value: Boolean);
    procedure SetUrlImagem(const Value: string);
    procedure onClick(Sender : TObject);
  public
    property Carregando:Boolean read FCarregando write SetCarregando;
    property UrlImagem:string read FUrlImagem write SetUrlImagem;
    property SelectedPicture: TPicture read FSelectedPicture;
  end;

var
  FrmSeletor: TFrmSeletor;

implementation

{ TImageList }

destructor TImageList.Destroy;
var
  i: Integer;
begin
  for i := 0 to Count - 1 do
    TImageInfo(inherited Items[i]).Free;
  inherited Destroy;
end;

function TImageList.AddImage(const AID: Integer; const AURL: string): TImageInfo;
begin
  Result := TImageInfo.Create;
  Result.ID := AID;
  Result.URL := AURL;
  Add(Result);
end;

function TImageList.GetImage(Index: Integer): TImageInfo;
begin
  Result := TImageInfo(inherited Items[Index]);
end;

{$R *.lfm}

{ TFrmSeletor }

constructor TFrmSeletor.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FSelectedPicture := TPicture.Create;
end;

destructor TFrmSeletor.Destroy;
begin
  FreeAndNil(FSelectedPicture);
  if Assigned(ImageList) then
    FreeAndNil(ImageList);
  inherited Destroy;
end;

procedure TFrmSeletor.DBCtrlGrid1MouseEnter(Sender: TObject);
begin
     FCarregando := False;
end;

procedure TFrmSeletor.FormMouseWheelDown(Sender: TObject; Shift: TShiftState;
  MousePos: TPoint; var Handled: Boolean);
begin
       ScrollBox1.SetFocus;
       ScrollBox1.VertScrollBar.Position := ScrollBox1.VertScrollBar.Position + 10;
end;

procedure TFrmSeletor.FormMouseWheelUp(Sender: TObject; Shift: TShiftState;
  MousePos: TPoint; var Handled: Boolean);
begin
       ScrollBox1.SetFocus;
       ScrollBox1.VertScrollBar.Position := ScrollBox1.VertScrollBar.Position - 10;
end;

procedure TFrmSeletor.FormShow(Sender: TObject);
var
  img      : TImage;
  xPosicao : integer;
  i        : integer;
  TempImage: TImageInfo;
begin
  if Assigned(ImageList) then
  begin
    xPosicao := 1;

    for i := 0 to ImageList.Count - 1 do
    begin
      TempImage := ImageList[i];
      img                  := TImage.Create(Self);
      img.Name             := 'img' + IntToStr(TempImage.ID);
      img.Parent           := ScrollBox1;
      img.Left             := 3; // Usando margem manual em vez de AlignWithMargins
      img.Top              := xPosicao + 3;
      img.Width            := 180;
      img.Height           := 106;
      img.Align            := alTop;
      img.Cursor           := crHandPoint;
      img.Center           := True;
      img.Proportional     := True;
      img.AutoSize         := False;
      img.Hint             := TempImage.URL;
      img.OnDblClick       := onClick;

      GetImageByUrl(TempImage.URL, img.Picture);

      xPosicao := xPosicao + 110;
    end;
  end;
end;

procedure TFrmSeletor.GetImageByUrl(URL: string; APicture: TPicture);
var
  Strm: TMemoryStream;
  vHTTPClient : TFPHTTPClient;
  Png: TPortableNetworkGraphic;
  Jpeg: TJPEGImage;
  Signature: array[0..7] of Byte;
begin
  if APicture = nil then Exit;

  Strm := TMemoryStream.Create;
  vHTTPClient := TFPHTTPClient.Create(nil);
  try
    try
      vHTTPClient.AllowRedirect := True;
      vHTTPClient.Get(URL, Strm);

      if Strm.Size > 0 then
      begin
        Strm.Position := 0;
        // Lê os primeiros bytes para identificar a assinatura
        if Strm.Read(Signature, SizeOf(Signature)) = SizeOf(Signature) then
        begin
          Strm.Position := 0; // Volta para o início

          // Detecção de PNG: 89 50 4E 47 0D 0A 1A 0A
          if (Signature[0] = $89) and (Signature[1] = $50) and (Signature[2] = $4E) and
             (Signature[3] = $47) and (Signature[4] = $0D) and (Signature[5] = $0A) and
             (Signature[6] = $1A) and (Signature[7] = $0A) then
          begin
            Png := TPortableNetworkGraphic.Create;
            try
              Png.LoadFromStream(Strm);
              APicture.Assign(Png);
            finally
              Png.Free;
            end;
          end
          // Detecção de JPEG: FF D8
          else if (Signature[0] = $FF) and (Signature[1] = $D8) then
          begin
            Jpeg := TJPEGImage.Create;
            try
              Jpeg.LoadFromStream(Strm);
              APicture.Assign(Jpeg);
            finally
              Jpeg.Free;
            end;
          end
          else
          begin
            // Tenta carregar genericamente se não detectou explicitamente
            try
              APicture.LoadFromStream(Strm);
            except
              // Ignora erros de formato desconhecido
            end;
          end;
        end;
      end;
    except
      // Ignora erros de download/conexão
    end;
  finally
    vHTTPClient.Free;
    Strm.Free;
  end;
end;

procedure TFrmSeletor.onClick(Sender: TObject);
begin
     FUrlImagem := TImage( Sender ).Hint;
     FSelectedPicture.Assign(TImage(Sender).Picture);
     close;
end;

procedure TFrmSeletor.SetCarregando(const Value: Boolean);
begin
  FCarregando := Value;
end;

procedure TFrmSeletor.SetUrlImagem(const Value: string);
begin
  FUrlImagem := Value;
end;

procedure TFrmSeletor.AdicionarImagem(const AID: Integer; const AURL: string);
begin
  if not Assigned(ImageList) then
    ImageList := TImageList.Create;
  ImageList.AddImage(AID, AURL);
end;

end.


