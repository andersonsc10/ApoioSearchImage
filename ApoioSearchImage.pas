unit ApoioSearchImage;

{$MODE DELPHI}
{$H+}

interface

uses
  SysUtils,
  Classes,
  StdCtrls,
  LCLIntf,
  LCLType,
  LMessages,
  Controls,
  Graphics,
  USeletor,
  ExtCtrls,
  Dialogs,
  Forms,
  fpHTTPClient,
  Base64,
  FPImage,
  IntfGraphics,
  StrUtils;

type
  TApoioSearchImage = class(TComponent)
  private
    FCaminhoImagem: string;
    FImagem: TPicture;
    FCosmos: Boolean;
    FHabilitaSeletor: boolean;
    FTipoImagem: string;
    FImgBase64: string;
    FTamanhoKB: Double;
    FMostrarBarraStatus: boolean;
    procedure stCaminhoImagem(const Value: string);
    function GetValorCampoHtml(FHTML, FTag, FTagNome: string; FProximos: Integer=0; const FResultado: TStringList = nil): string;
    procedure setFImagem(const Value: TPicture);
    Function ConvertJPG_BMP(xFile: string):TMemoryStream;
    procedure setCosmos(const Value: Boolean);
    procedure SetHabilitaSeletor(const Value: boolean);
    function VerificarAssinaturaJPEG(xFile: string): Boolean;
    function RepararJPEG(xFile: string): Boolean;
    function IdentificarTipoImagem(const FileName: string): string;
    function ImageFileToBase64(const FilePath: string): string;
    procedure DownloadImage(const AURL, AFileName: string);

  public
    procedure Buscar(Codigo:string;Descricao:string; NomeDaImagem : string = '');
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property CaminhoDaImagem    : string     read FCaminhoImagem      write stCaminhoImagem;
    property Imagem             : TPicture   read FImagem             write setFImagem;
    property ConsultarNaCosmos  : Boolean    read FCosmos             write setCosmos;
    property HabilitaSeletor    : boolean    read FHabilitaSeletor    write SetHabilitaSeletor;
    property TipoImagem         : string     read FTipoImagem         write FTipoImagem;
    property ImgBase64          : string     read FImgBase64          write FImgBase64;
    property TamanhoKB          : Double     read FTamanhoKB          write FTamanhoKB;
    property MostrarBarraStatus : boolean    read FMostrarBarraStatus write FMostrarBarraStatus;
end;

procedure Register;

implementation

uses
  Frm_StatusX, Math, opensslsockets;

procedure Register;
begin
  RegisterComponents('Apoio', [TApoioSearchImage]);
end;

{ TApoioSearchImage }

function TApoioSearchImage.ImageFileToBase64(const FilePath: string): string;
var
  MemoryStream: TMemoryStream;
  Base64Stream: TStringStream;
  Picture: TPicture;
  FileExt: string;
begin
  Result := '';
  MemoryStream := TMemoryStream.Create;
  Base64Stream := TStringStream.Create;
  Picture := TPicture.Create;

  try
    try
      try
        Picture.LoadFromFile(FilePath);
      except
        on E: Exception  do
        begin
          FreeAndNil(Picture);
          Picture := TPicture.Create;
          try
            FileExt := LowerCase(ExtractFileExt(FilePath));
            if FileExt = '.jpg' then
            begin
              Picture.Graphic := TJPEGImage.Create; // Correção para carregar JPEG corretamente
              Picture.Graphic.LoadFromFile(FilePath);
            end
            else if FileExt = '.png' then
            begin
              Picture.Graphic := TPortableNetworkGraphic.Create;
              Picture.Graphic.LoadFromFile(FilePath);
            end
            else if FileExt = '.gif' then
            begin
              Picture.Graphic := TGIFImage.Create;
              Picture.Graphic.LoadFromFile(FilePath);
            end
            else if FileExt = '.bmp' then
            begin
              Picture.Graphic := TBitmap.Create;
              Picture.Graphic.LoadFromFile(FilePath);
            end
            else
              Result := '';
          except
            FreeAndNil(Picture);
            Result := ''; // Retorna uma string vazia para evitar falhas
            Exit;
          end;
        end;
      end;
      Picture.Graphic.SaveToStream(MemoryStream);
    finally
      Picture.Free;
    end;
    MemoryStream.Position := 0;

    FTamanhoKB := MemoryStream.Size / 1024;

    // Ler os dados do MemoryStream para uma string
    SetLength(Result, MemoryStream.Size);
    MemoryStream.Position := 0;
    MemoryStream.Read(Result[1], MemoryStream.Size);

    // Converter para Base64
    Result := EncodeStringBase64(Result);
  finally
    MemoryStream.Free;
    Base64Stream.Free;
  end;
end;

procedure TApoioSearchImage.DownloadImage(const AURL, AFileName: string);
var
  HTTPClient: TFPHTTPClient;
  FileStream: TFileStream;
begin
  HTTPClient := TFPHTTPClient.Create(nil);
  try
    HTTPClient.AllowRedirect := True;
    FileStream := TFileStream.Create(AFileName, fmCreate);
    try
      HTTPClient.Get(AURL, FileStream);
    finally
      FileStream.Free;
    end;
  finally
    HTTPClient.Free;
  end;
end;

procedure TApoioSearchImage.Buscar(Codigo: string; Descricao: string; NomeDaImagem : string = '');
var
  Pesquisa, Response, img64, memo2 : string;
  Resultado                        : TStringList;
  HttpClient                       : TFPHTTPClient;
  AStream, TempStream              : TMemoryStream;
  DownloadOK                       : Boolean;
  I, retorno                       : Integer;
  FrmStatus                        : TfrmStatusx;
  ResponseStream                   : TStringStream;
  ResponseBytes                    : TBytes;
  Conteudo                         : string;
  Buffer                           : TBytes;
  FCaminhoTemp                     : String;
begin
  try
    if FMostrarBarraStatus then
    begin
      FrmStatus := TfrmStatusx.Create(nil);
      FrmStatus.Show;
      FrmStatus.BringToFront;
    end;
    Application.ProcessMessages;

    HttpClient     := TFPHTTPClient.Create(nil);
    DownloadOK     := False;
    if Length(NomeDaImagem) > 0 then
      FCaminhoTemp := IncludeTrailingPathDelimiter(FCaminhoImagem) + NomeDaImagem + '.jpg'
    else
      FCaminhoTemp := IncludeTrailingPathDelimiter(FCaminhoImagem) + Codigo + '.jpg';

    if not DirectoryExists(ExtractFilePath(FCaminhoTemp)) then
      ForceDirectories(ExtractFilePath(FCaminhoTemp));

    try
      if FileExists(FCaminhoTemp) then
        DeleteFile(FCaminhoTemp);

            if FCosmos then
            begin
              AStream := TMemoryStream.Create;
              try
                try
                  HttpClient.Get('https://cdn-cosmos.bluesoft.com.br/products/' + Codigo, AStream);
                  if AStream.Size > 0 then
                  begin
                    SetLength(Buffer, Min(AStream.Size, 512));
                    AStream.Position := 0;
                    AStream.ReadBuffer(Buffer[0], Length(Buffer));
                    Conteudo := TEncoding.UTF8.GetString(Buffer);

                    if (Pos('<html', LowerCase(Conteudo)) > 0) or (Pos('404', Conteudo) > 0) then
                      retorno := -1
                    else
                      retorno := 0;

                    if retorno = 0 then
                    begin
                        AStream.Position := 0;
                        try
                          FImagem.LoadFromStream(AStream);
                          AStream.Position := 0;
                          AStream.SaveToFile(FCaminhoTemp);
                          retorno := 0;
                        except
                          on E: Exception do
                            retorno := -1;
                        end;
                    end;
                  end
                  else
                    retorno := -1;
                except
                  retorno := -1;
                end;

                if (retorno = 0) and FileExists(FCaminhoTemp) then
                begin
                  SetLength(ResponseBytes, AStream.Size);
                  AStream.Position := 0;
                  AStream.ReadBuffer(ResponseBytes[0], Length(ResponseBytes));
                  FImgBase64 := ImageFileToBase64(FCaminhoTemp);
                  DownloadOK := True;
                end;
              finally
                AStream.Free;
              end;
            end;
    except
      DownloadOK := False;
    end;

    if not DownloadOK then
    begin
      Pesquisa  := Trim(Codigo + ' + ' + Descricao).Replace(' ', '+');
      Resultado := TStringList.Create;
      try
        ResponseStream := TStringStream.Create('', TEncoding.ANSI);
        try
          HttpClient.Get('https://www.google.com/search?q=' + Pesquisa + '&tbm=isch', ResponseStream);
          SetLength(ResponseBytes, ResponseStream.Size);
          ResponseStream.Position := 0;
          ResponseStream.ReadBuffer(ResponseBytes[0], Length(ResponseBytes));
          Response := TEncoding.ANSI.GetString(ResponseBytes);
        finally
          ResponseStream.Free;
        end;

        GetValorCampoHtml(Response, 'IMG', '', 0, Resultado);

        if Resultado.Count > 1 then
        begin
          img64 := Resultado[1].Replace('data:image/jpeg;base64,', '');

          if FHabilitaSeletor then
          begin
            FrmSeletor := TFrmSeletor.Create(nil);
            try
              FrmSeletor.Carregando := True;
              // Passar os dados para o FrmSeletor de forma apropriada
              for I := 0 to Pred(Resultado.Count) do
                if Pos('http', Resultado[I]) > 0 then
                begin
                  // Adicionando dados à lista de imagens no FrmSeletor
                  FrmSeletor.AdicionarImagem(I + 1, Resultado[I]);
                end;

              FrmSeletor.ShowModal;
              img64 := FrmSeletor.UrlImagem;

              if (img64 <> '') and (FrmSeletor.SelectedPicture.Graphic <> nil) and (not FrmSeletor.SelectedPicture.Graphic.Empty) then
              begin
                try
                  if FrmSeletor.SelectedPicture.Graphic is TJPEGImage then
                    FrmSeletor.SelectedPicture.SaveToFile(FCaminhoTemp)
                  else
                  begin
                    with TJPEGImage.Create do
                    try
                      Assign(FrmSeletor.SelectedPicture.Graphic);
                      SaveToFile(FCaminhoTemp);
                    finally
                      Free;
                    end;
                  end;
                except
                end;
              end;
            finally
              FrmSeletor.Free;
            end;
          end;
        end;

        if (img64 <> '') and (not FileExists(FCaminhoTemp)) then
          DownloadImage(img64, FCaminhoTemp);

        if FileExists(FCaminhoTemp) then
        begin
          AStream := TMemoryStream.Create;
          try
            TempStream := ConvertJPG_BMP(FCaminhoTemp);
            if TempStream <> nil then
            begin
              try
                AStream.LoadFromStream(TempStream);
                AStream.Position := 0;
              finally
                TempStream.Free;
              end;
            end;
            FImgBase64 := ImageFileToBase64(FCaminhoTemp);
            FImagem.LoadFromFile(FCaminhoTemp);
          finally
            AStream.Free;
          end;
        end;
      finally
        Resultado.Free;
      end;
    end;
  except
    on E: Exception do
    begin
      memo2   := Copy(Response, Pos('src="https://', Response) + 5);
      memo2   := Copy(memo2, 1, Pos('"', memo2) - 1);
      // Substituindo URLDownloadToFile por método compatível com Lazarus
      try
        DownloadImage(memo2, FCaminhoTemp);
      except
        // Se não conseguir baixar, não faz nada
      end;
      AStream := TMemoryStream.Create;
      try
        if FileExists(FCaminhoTemp) then
        begin
          TempStream := ConvertJPG_BMP(FCaminhoTemp);
          if TempStream <> nil then
          begin
            try
              AStream.LoadFromStream(TempStream);
              AStream.Position := 0;
            finally
              TempStream.Free;
            end;
          end;
          FImgBase64 := ImageFileToBase64(FCaminhoTemp);
        end;
      finally
        AStream.Free;
      end;
    end;
  end;

  HttpClient.Free;
  if FMostrarBarraStatus then
    FrmStatus.Free;
end;

function TApoioSearchImage.VerificarAssinaturaJPEG(xFile: string): Boolean;
var
  FileStream: TFileStream;
  StartBytes: Word;
  EndBytes: Word;
begin
  Result := False;
  if not FileExists(xFile) then
    Exit;

  FileStream := TFileStream.Create(xFile, fmOpenRead or fmShareDenyNone);
  try
    // Verifica se o arquivo come�a com a assinatura JPEG (FFD8)
    FileStream.Read(StartBytes, SizeOf(StartBytes));
    StartBytes := Swap(StartBytes); // Converte para o formato correto de leitura
    if StartBytes <> $FFD8 then
      Exit; // N�o � um arquivo JPEG v�lido

    // Agora, verifica se o arquivo termina com a assinatura JPEG (FFD9)
    FileStream.Seek(-2, soEnd);  // Move para os �ltimos 2 bytes
    FileStream.Read(EndBytes, SizeOf(EndBytes));
    EndBytes := Swap(EndBytes); // Converte para o formato correto de leitura
    if EndBytes <> $FFD9 then
      Exit; // N�o � um arquivo JPEG v�lido

    // Se as assinaturas inicial e final est�o corretas, o arquivo � um JPEG v�lido
    Result := True;
  finally
    FileStream.Free;
  end;
end;

function TApoioSearchImage.RepararJPEG(xFile: string): Boolean;
var
  JPG: TJPEGImage;
  FotoStream: TMemoryStream;
begin
  Result     := False;
  JPG        := TJPEGImage.Create;
  FotoStream := TMemoryStream.Create;
  try
    try
      JPG.LoadFromFile(xFile);

      JPG.SaveToFile(xFile);
      Result := True;
    except
      on E: Exception do
      begin

      end;
    end;
  finally
    JPG.Free;
    FotoStream.Free;
  end;
end;

function TApoioSearchImage.ConvertJPG_BMP(xFile: string): TMemoryStream;
var
  BMP     : TBitmap;
  JPG     : TJPEGImage;
  Foto    : TMemoryStream;
  vPassou : Boolean;
begin
  Result  := nil;
  vPassou := false;
                //or (not VerificarAssinaturaJPEG(xFile))
  if (LowerCase(ExtractFileExt(xFile)) = '.jpg')  then  // Correção: verificar se é realmente um arquivo JPG
  begin
        JPG := TJPEGImage.Create;
        try

          try
              try
                JPG.LoadFromFile(xFile);
                vPassou := True;
              except

              end;
          finally
              try
                 if RepararJPEG(xFile) then
                 begin
                     JPG.Free;
                     JPG := TJPEGImage.Create;
                     JPG.LoadFromFile(xFile);
                 end;
                 vPassou := True;
              except

              end;
          end;

          try
            if vPassou then
            begin
                BMP           := TBitmap.Create;
                BMP.Assign(JPG);
                Foto          := TMemoryStream.Create;
                BMP.SaveToStream(Foto);
                Foto.Position := 0;
                Result        := Foto;
                FImagem.Assign(JPG);
            end;
          finally
            FreeAndNil(BMP);
          end;
        finally
          FreeAndNil(JPG);
        end;
  end;
end;

constructor TApoioSearchImage.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FImagem := TPicture.create;
end;

destructor TApoioSearchImage.Destroy;
begin
  FreeAndNil(fimagem);
  inherited destroy;
end;

function TApoioSearchImage.GetValorCampoHtml(FHTML, FTag, FTagNome: string;
  FProximos: Integer; const FResultado: TStringList): string;
var
  HTML: string;
  TagStart, TagEnd: Integer;
  SrcStart, SrcEnd: Integer;
  SrcValue: string;
  FoundCount: Integer;
begin
  Result := '';
  HTML := UpperCase(FHTML);
  FTag := UpperCase(FTag);

  FoundCount := 0;
  TagStart := 1;

  while (TagStart > 0) and (TagStart <= Length(HTML)) do
  begin
    // Procura pela tag especificada
    TagStart := PosEx('<' + FTag + ' ', HTML, TagStart);
    if TagStart = 0 then Break;

    // Encontra o final da tag
    TagEnd := PosEx('>', HTML, TagStart);
    if TagEnd = 0 then Break;

    // Procura pelo atributo src
    SrcStart := PosEx('SRC="', HTML, TagStart);
    if SrcStart = 0 then
    begin
      SrcStart := PosEx('SRC=', HTML, TagStart);
      if SrcStart <> 0 then
      begin
        SrcStart := PosEx('=', Copy(HTML, SrcStart, TagEnd - SrcStart)) + SrcStart;
        SrcStart := SrcStart + 1; // Pula o sinal de igual
        if (SrcStart <= Length(HTML)) and (HTML[SrcStart] = '"') then
          Inc(SrcStart); // Pula aspas
        SrcEnd := PosEx(' ', HTML, SrcStart);
        if (SrcEnd = 0) or (SrcEnd > TagEnd) then
          SrcEnd := TagEnd;
        if HTML[SrcEnd-1] = '"' then
          Dec(SrcEnd); // Remove aspas
      end;
    end
    else
    begin
      SrcStart := SrcStart + 5; // Pula 'SRC="'
      SrcEnd := PosEx('"', HTML, SrcStart);
    end;

    if (SrcStart > 0) and (SrcEnd > SrcStart) then
    begin
      SrcValue := Copy(FHTML, SrcStart, SrcEnd - SrcStart); // Usa FHTML original para manter maiúsculas/minúsculas

      if Assigned(FResultado) then
        FResultado.Add(SrcValue)
      else
      begin
        Result := Result + SrcValue;
        Exit;
      end;
    end;

    Inc(FoundCount);
    if (FProximos > 0) and (FoundCount >= FProximos) then
      Break;

    TagStart := TagEnd + 1;
  end;
end;

function TApoioSearchImage.IdentificarTipoImagem(const FileName: string): string;
var
  FileStream: TFileStream;
  Buffer: array[0..7] of Byte; // Buffer para os primeiros bytes do arquivo
begin
  Result := 'Desconhecido'; // Valor padr�o caso o tipo n�o seja identificado

  // Abrir o arquivo em modo leitura
  FileStream := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    // Ler os primeiros 8 bytes (alguns formatos como PNG precisam de mais de 4)
    FileStream.ReadBuffer(Buffer, SizeOf(Buffer));

    // Verificar se � um arquivo JPEG (Assinatura: FF D8 FF)
    if (Buffer[0] = $FF) and (Buffer[1] = $D8) and (Buffer[2] = $FF) then
      Result := 'JPEG'

    // Verificar se � um arquivo PNG (Assinatura: 89 50 4E 47 0D 0A 1A 0A)
    else if (Buffer[0] = $89) and (Buffer[1] = $50) and (Buffer[2] = $4E) and
            (Buffer[3] = $47) and (Buffer[4] = $0D) and (Buffer[5] = $0A) and
            (Buffer[6] = $1A) and (Buffer[7] = $0A) then
      Result := 'PNG'

    // Verificar se � um arquivo GIF (Assinatura: GIF87a ou GIF89a)
    else if (Buffer[0] = $47) and (Buffer[1] = $49) and (Buffer[2] = $46) then
      Result := 'GIF'

    // Verificar se � um arquivo BMP (Assinatura: 42 4D)
    else if (Buffer[0] = $42) and (Buffer[1] = $4D) then
      Result := 'BMP';

  finally
    FileStream.Free; // Fechar o arquivo
  end;
end;

procedure TApoioSearchImage.setCosmos(const Value: Boolean);
begin
  FCosmos := Value;
end;

procedure TApoioSearchImage.setFImagem(const Value: TPicture);
begin
  FImagem := Value;
end;

procedure TApoioSearchImage.SetHabilitaSeletor(const Value: boolean);
begin
  FHabilitaSeletor := Value;
end;

procedure TApoioSearchImage.stCaminhoImagem(const Value: string);
begin
  FCaminhoImagem := Value;
end;

end.
