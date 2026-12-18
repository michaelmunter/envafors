Attribute VB_Name = "Ejendomsopdatering"
Option Explicit

' Import this module in the workbook containing the two tables.
Public Sub OpdaterEjendomme()
    Dim master As ListObject, source As ListObject, query As QueryTable
    Dim fields As Variant, dest(0 To 4) As Range, srcCol(0 To 4) As Long
    Dim previous(0 To 4) As Variant, values() As Variant
    Dim sourceRows As Object, used As Object, data As Variant
    Dim rowMap() As Long, id As String, srcKey As Long
    Dim r As Long, c As Long, written As Long, n As Long
    Dim hadEvents As Boolean, message As String
    Dim masterKeys As Range
    Dim restoreFailed As Boolean

    hadEvents = Application.EnableEvents
    On Error GoTo Failed
    Set master = ThisWorkbook.Worksheets("Ejendomme").ListObjects("BFE_liste")
    Set source = ThisWorkbook.Worksheets("Registerdata").ListObjects("BBR_Ejendomme")
    If master.ListRows.Count = 0 Then Exit Sub
    If master.Parent.ProtectContents And Not master.Parent.ProtectionMode Then _
        Err.Raise vbObjectError + 1, , "Fjern arkbeskyttelsen paa Ejendomme foer opdatering."

    ' ChrW keeps the importable .bas file ASCII on Danish Windows.
    fields = Array("Adresse", "Anvendelse (BBR)", "Antal opf" & ChrW(248) & "rte bygninger", _
                   "Antal opf" & ChrW(248) & "rte anl" & ChrW(230) & "g", "Bem" & ChrW(230) & "rkning")

    Application.EnableEvents = False
    Set query = source.QueryTable
    If query.Refreshing Then Err.Raise vbObjectError + 2, , "Registerdata opdateres allerede. Vent og proev igen."
    If Not query.Refresh(BackgroundQuery:=False) Then Err.Raise vbObjectError + 3, , "Registeropslaget blev afbrudt."
    If query.Refreshing Then Err.Raise vbObjectError + 4, , "Registeropslaget er endnu ikke afsluttet."

    Set sourceRows = CreateObject("Scripting.Dictionary")
    srcKey = source.ListColumns("BFE").Index
    For c = 0 To UBound(fields)
        srcCol(c) = source.ListColumns(fields(c)).Index
    Next c
    If source.ListRows.Count > 0 Then
        data = source.DataBodyRange.Value2
        For r = 1 To UBound(data, 1)
            id = Trim$(CStr(data(r, srcKey)))
            If Len(id) > 0 Then
                If sourceRows.Exists(id) Then Err.Raise vbObjectError + 5, , "Gentaget BFE i Registerdata: " & id
                sourceRows.Add id, r
            ElseIf source.ListRows.Count > 1 Or Application.CountA(source.DataBodyRange) > 0 Then
                Err.Raise vbObjectError + 5, , "Tomt BFE i Registerdata. Kontroller registertabellen."
            End If
            For c = 0 To UBound(fields)
                If IsError(data(r, srcCol(c))) Then Err.Raise vbObjectError + 6, , _
                    "Cellefejl i Registerdata for BFE " & id & " (" & fields(c) & ")."
            Next c
        Next r
    End If

    Set used = CreateObject("Scripting.Dictionary")
    n = master.ListRows.Count
    ReDim rowMap(1 To n)
    Set masterKeys = master.ListColumns("BFE").DataBodyRange
    For r = 1 To n
        id = Trim$(CStr(masterKeys.Cells(r, 1).Value2))
        If Len(id) > 0 Then
            If used.Exists(id) Then Err.Raise vbObjectError + 7, , "BFE " & id & " staar flere gange i Ejendomme."
            If Not sourceRows.Exists(id) Then Err.Raise vbObjectError + 8, , "BFE " & id & " mangler i Registerdata."
            used.Add id, True
            rowMap(r) = sourceRows(id)
        End If
    Next r
    If used.Count <> sourceRows.Count Then Err.Raise vbObjectError + 9, , "De to tabeller indeholder forskellige BFE-numre."

    For c = 0 To UBound(fields)
        Set dest(c) = master.ListColumns(fields(c)).DataBodyRange
        previous(c) = dest(c).Formula2
    Next c
    For c = 0 To UBound(fields)
        ReDim values(1 To n, 1 To 1)
        For r = 1 To n
            If rowMap(r) > 0 Then
                values(r, 1) = data(rowMap(r), srcCol(c))
                If VarType(values(r, 1)) = vbString Then
                    Select Case Left$(values(r, 1), 1)
                        Case "=", "+", "-", "@", "'"
                            values(r, 1) = "'" & values(r, 1)
                    End Select
                End If
            End If
        Next r
        written = c + 1
        dest(c).Value2 = values
    Next c
    Application.EnableEvents = hadEvents
    MsgBox used.Count & " ejendomme opdateret.", vbInformation
    Exit Sub

Failed:
    message = Err.Description
    On Error Resume Next
    For c = 0 To written - 1
        Err.Clear
        dest(c).Formula2 = previous(c)
        If Err.Number <> 0 Then restoreFailed = True
    Next c
    Application.EnableEvents = hadEvents
    If restoreFailed Then message = message & vbCrLf & "Kontroller registerkolonnerne inden du gemmer."
    MsgBox message, vbExclamation, "Opdatering af ejendomme stoppet"
End Sub
