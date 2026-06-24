namespace ALProject.ALProject;
using Microsoft.Sales.Document;
using GreenBuild.GreenBuild;
using Microsoft.Foundation.NoSeries;
using System.Utilities;
using System.Email;
using Microsoft.Sales.History;
using Microsoft.Sales.Posting;
using Microsoft.Sales.Reminder;
using Microsoft.Sales.Customer;
codeunit 60003 "GE Inst. Billing Mgt"
{
    SingleInstance = false;
    trigger OnRun()
    var
        Batch: Record "GE Inst. Batch Header";
    begin
        RunBilling();

        // PrepareInvoices(Batch);
        // PostMultipleInvoices(Batch."No.");
    end;

    procedure RunBilling()
    var
        Property: Record "property";
    begin

        Property.Reset();
        if Property.FindSet() then
            repeat
                RunForProperty(Property.Code);
            until Property.Next() = 0;
    end;

    // procedure RunForProperty(PropertyNo: Code[20])
    // var
    //     BatchHdr: Record "GE Inst. Batch Header";
    //     TodayDate: Date;
    //     BaseDate: Date;
    //     SalesInv: Record "Sales Invoice Header";
    // begin
    //     TodayDate := WorkDate();
    //     // Create Batch Header
    //     BatchHdr.Init();
    //     BatchHdr."No." := CreateBatchNo();
    //     BatchHdr."Property No." := PropertyNo;

    //     BaseDate := DMY2Date(1, Date2DMY(Today, 2), Date2DMY(Today, 3));
    //     BatchHdr."Due Date From" := BaseDate;
    //     BatchHdr."Due Date To" := CalcDate('<1M-1D>', BaseDate);
    //     BatchHdr."Posting Date" := TodayDate;
    //     BatchHdr.Status := BatchHdr.Status::Open;
    //     BatchHdr.Description := Format(BaseDate, 0, '<Month Text,3> <Year4>');
    //     BatchHdr.Insert(true);

    //     // Generate lines (reuse existing logic)
    //     FillBatchLines(BatchHdr);
    //     PrepareInvoices(BatchHdr);

    //     // BatchMgt.CreateDraftInvoices(BatchHdr);
    //     //  SendSalesInvoiceEmail(SalesInv);
    // end;
    procedure RunForProperty(PropertyNo: Code[20])
    var
        BatchHdr: Record "GE Inst. Batch Header";
        TodayDate: Date;
        BaseDate: Date;
        DueFrom: Date;
        DueTo: Date;
    begin
        TodayDate := WorkDate();
        BaseDate := DMY2Date(1, Date2DMY(TodayDate, 2), Date2DMY(TodayDate, 3));
        DueFrom := BaseDate;
        DueTo := CalcDate('<1M-1D>', BaseDate);

        // ✅ NEW: If no due lines for this month, skip creating batch header
        if not HasDueLines(PropertyNo, DueFrom, DueTo) then
            exit;

        // Create Batch Header
        BatchHdr.Init();
        BatchHdr."No." := CreateBatchNo();
        BatchHdr."Property No." := PropertyNo;
        BatchHdr."Due Date From" := DueFrom;
        BatchHdr."Due Date To" := DueTo;
        BatchHdr."Posting Date" := TodayDate;
        BatchHdr.Status := BatchHdr.Status::Open;
        BatchHdr.Description := Format(BaseDate, 0, '<Month Text,3> <Year4>');
        BatchHdr.Insert(true);

        // Generate lines (reuse existing logic)
        FillBatchLines(BatchHdr);
        PrepareInvoices(BatchHdr);

        // BatchMgt.CreateDraftInvoices(BatchHdr);
        // SendSalesInvoiceEmail(SalesInv);
    end;

    // ✅ NEW: Checks whether there are any due payment lines for given property + date range
    local procedure HasDueLines(PropertyNo: Code[20]; DueFrom: Date; DueTo: Date): Boolean
    var
        PayLine: Record "Payment Schedule Table";
    begin
        PayLine.Reset();
        PayLine.SetRange("Property", PropertyNo);
        PayLine.SetRange("Due Date", DueFrom, DueTo);
        PayLine.SetRange(Closed, false);

        exit(PayLine.FindFirst());
    end;

    local procedure CreateBatchNo(): Code[20]
    var
        Setup: Record "GE Inst. Billing Setup";
        NoSeriesMgt: Codeunit "No. Series";
    begin
        Setup.Get('SETUP');
        exit(NoSeriesMgt.GetNextNo(Setup."Batch No. Series", WorkDate(), true));
    end;

    procedure FillBatchLines(var Batch: Record "GE Inst. Batch Header")
    var
        BatchLine: Record "GE Inst. Batch Line";
        NextLineNo: Integer;
        PayLine: Record "Payment Schedule Table";
        Unit: Record Unit;
    begin
        Batch.TestField("Property No.");
        Batch.TestField("Due Date From");
        Batch.TestField("Due Date To");
        // Remove previous lines (optional; or keep and only add missing)
        BatchLine.SetRange("Batch No.", Batch."No.");
        if BatchLine.FindSet() then
            BatchLine.DeleteAll();

        NextLineNo := 10000;

        PayLine.Reset();
        PayLine.SetRange("Property", Batch."Property No.");
        PayLine.SetRange("Due Date", Batch."Due Date From", Batch."Due Date To");
        PayLine.SetRange(Closed, false);
        // add any other filters: Amount > 0, not cancelled, etc.
        if PayLine.FindSet() then begin
            repeat
                BatchLine.Init();
                BatchLine."Batch No." := Batch."No.";
                BatchLine."Line No." := NextLineNo;
                BatchLine.Insert(true);
                NextLineNo += 10000;
                Unit.Get(PayLine."Unit No.");
                //Unit.SetRange("No.", PayLine."Unit No.");
                BatchLine."Customer No." := Unit."Customer No.";
                BatchLine."Property No." := PayLine."Property";
                BatchLine."Unit No." := PayLine."Unit No.";
                BatchLine."Plan No." := PayLine."Plan No.";
                BatchLine."Plan Line No." := PayLine."Line No.";
                BatchLine."Due Date" := PayLine."Due Date";
                BatchLine.Amount := PayLine.Amount;
                BatchLine.Status := BatchLine.Status::Ready;

                SnapshotEmail(BatchLine);

                BatchLine.Modify();
            until PayLine.Next() = 0;
            Message('%1 lines generated for batch %2', PayLine.Count(), Batch."No.");
        end else
            Message('No due lines found for property %1 in the given date range.', Batch."Property No.");
    end;

    procedure CreateInvoiceFromBatchLine(
        Batch: Record "GE Inst. Batch Header";
        BatchLine: Record "GE Inst. Batch Line")
    var
        SalesHdr: Record "Sales Header";
        SalesLine: Record "Sales Line";
        Setup: Record "GE Inst. Billing Setup";
        UnitRec: Record Unit;
    begin
        if BatchLine."Sales Invoice No." <> '' then
            exit;
        Setup.Get('SETUP');

        // ----------------------------
        // Get Unit (CORRECT WAY)
        // ----------------------------
        if not UnitRec.Get(BatchLine."Unit No.") then
            Error('Unit %1 not found.', BatchLine."Unit No.");

        // ----------------------------
        // Create Sales Invoice Header
        // ----------------------------
        SalesHdr.Init();
        SalesHdr."Document Type" := SalesHdr."Document Type"::Invoice;
        SalesHdr.Insert(true);

        SalesHdr.Validate("Sell-to Customer No.", BatchLine."Customer No.");
        SalesHdr.Validate("Posting Date", Today);
        SalesHdr.Validate("Document Date", Today);
        SalesHdr.Validate("Due Date", BatchLine."Due Date");
        SalesHdr.Validate("Dimension Set ID", UnitRec."Dimension Set ID");
        SalesHdr.Modify(true);
        // ----------------------------
        // Create Sales Invoice Line
        // ----------------------------
        SalesLine.Init();
        SalesLine."Document Type" := SalesLine."Document Type"::Invoice;
        SalesLine."Document No." := SalesHdr."No.";

        // ❗ Line No must be incremental (not Plan Line No)
        SalesLine."Line No." := BatchLine."Plan Line No.";
        SalesLine.Insert(true);

        SalesLine.Type := SalesLine.Type::Item;
        SalesLine.Validate("No.", UnitRec."Item No.");
        SalesLine.Validate(Unit, UnitRec."Item No.");
        SalesLine.Validate(Quantity, 1);
        SalesLine.Validate("Unit Price", BatchLine.Amount);

        SalesLine.Description :=
            StrSubstNo(
                'Installment Due %1 - Unit %2',
                Format(BatchLine."Due Date"),
                BatchLine."Unit No.");

        if Setup."Gen. Prod. Posting Group" <> '' then
            SalesLine.Validate("Gen. Prod. Posting Group", Setup."Gen. Prod. Posting Group");

        if Setup."VAT Prod. Posting Group" <> '' then
            SalesLine.Validate("VAT Prod. Posting Group", Setup."VAT Prod. Posting Group");

        SalesLine.Modify(true);
        // ----------------------------
        // Update Batch Line
        // ----------------------------
        BatchLine."Sales Invoice No." := SalesHdr."No.";
        BatchLine.Status := BatchLine.Status::Prepared;
        BatchLine.Modify();
    end;

    procedure PrepareInvoices(var Batch: Record "GE Inst. Batch Header")
    var
        Setup: Record "GE Inst. Billing Setup";
        Line: Record "GE Inst. Batch Line";
        SalesHdr: Record "Sales Header";
        ExistingHdrNo: Code[20];
    begin
        Setup.Get('SETUP');

        Line.SetRange("Batch No.", Batch."No.");
        Line.SetRange(Status, Line.Status::Ready);
        if not Line.FindSet(true) then
            exit;
        repeat
            Clear(ExistingHdrNo);
            // Grouping approach: ONE invoice per customer per batch (simple & common)
            ExistingHdrNo := GetOrCreateSalesInvoiceHeader(Batch, Line."Unit No.");

            CreateOrUpdateInvoiceLine(Setup, ExistingHdrNo, Line);

            Line."Sales Invoice No." := ExistingHdrNo;
            Line.Status := Line.Status::Prepared;
            Line.Modify(true);
        //MarkPayLinePrepared(Line);

        until Line.Next() = 0;

        Batch.Status := Batch.Status::Prepared;
        Batch.Modify(true);
    end;

    procedure CollectInvoiceNos(BatchNo: Code[20]; var InvoiceNos: List of [Code[20]])
    var
        Line: Record "GE Inst. Batch Line";
    begin
        Clear(InvoiceNos);
        Line.SetRange("Batch No.", BatchNo);
        Line.SetRange(Status, Line.Status::Prepared);
        if Line.FindSet() then
            repeat
                if Line."Sales Invoice No." <> '' then
                    if not InvoiceNos.Contains(Line."Sales Invoice No.") then
                        InvoiceNos.Add(Line."Sales Invoice No.");
            until Line.Next() = 0;
    end;

    procedure PostMultipleInvoices(BatchNo: Code[20])
    var
        InvoiceNos: List of [Code[20]];
        InvoiceNo: Code[20];
        BatchLine: Record "GE Inst. Batch Line";
        Batch: Record "GE Inst. Batch Header";
        postedsalesinc: Record "Sales Invoice Header";
        PostedInvoiceNo: Code[20];
    begin
        CollectInvoiceNos(BatchNo, InvoiceNos);

        foreach InvoiceNo in InvoiceNos do begin
            // PostSingleInvoice(InvoiceNo);
            PostedInvoiceNo := PostSingleInvoice(InvoiceNo);
            COMMIT; // VERY IMPORTANT

            BatchLine.SetRange("Batch No.", BatchNo);
            BatchLine.SetRange("Sales Invoice No.", InvoiceNo);
            if BatchLine.FindSet() then begin
                repeat
                    BatchLine."Posted Invoice No." := PostedInvoiceNo;
                    BatchLine.Status := BatchLine.Status::Posted;
                    BatchLine."Sales Invoice No." := '';
                    BatchLine.Modify(true);
                    postedsalesinc.SetRange("Pre-Assigned No.", InvoiceNo);
                    if postedsalesinc.FindFirst() then
                        SendSalesInvoiceEmail(postedsalesinc);

                // UpdateLinesAfterPostAndSend(BatchNo, InvoiceNo, PostedInvoiceNo);
                until BatchLine.Next() = 0;
            end;
        end;
    end;

    procedure PostSingleInvoice(InvoiceNo: Code[20]): Code[20]
    var
        SalesHdr: Record "Sales Header";
        PostedInvHdr: Record "Sales Invoice Header";
        SalesPost: Codeunit "Sales-Post";
    begin
        SalesHdr.Get(SalesHdr."Document Type"::Invoice, InvoiceNo);
        SalesPost.Run(SalesHdr);

        // Get posted invoice
        PostedInvHdr.SetRange("Pre-Assigned No.", InvoiceNo);
        //  if PostedInvHdr.FindLast() then
        if PostedInvHdr.FindSet() then
            repeat
                if PostedInvHdr."Pre-Assigned No." = InvoiceNo then
                    exit(PostedInvHdr."No.");
            until PostedInvHdr.Next() = 0;
        Error('Posted invoice not found for %1', InvoiceNo);
    end;


    // procedure PostAndSendBatch(var Batch: Record "GE Inst. Batch Header")
    // var
    //     Line: Record "GE Inst. Batch Line";
    //     SalesHdr: Record "Sales Header";
    //     PostedInvNo: Code[20];
    // begin
    //     Line.SetRange("Batch No.", Batch."No.");
    //     Line.SetRange(Status, Line.Status::Prepared);

    //     if not Line.FindSet(true) then
    //         exit;

    //     // Post per distinct Sales Invoice No.
    //     PostDistinctInvoicesAndSend(Batch);
    //     // If everything sent successfully you can mark:
    //     Batch.Status := Batch.Status::Sent;
    //     Batch.Modify(true);
    // end;

    // ---------------- Helpers ----------------

    local procedure SnapshotEmail(var BatchLine: Record "GE Inst. Batch Line")
    var
        Comm: Record Unit;
        Cust: Record Customer;
    begin
        // Priority 1: Customer Communication
        if Comm.Get(BatchLine."Customer No.") then begin
            BatchLine."Email To" := Comm."E-Mail";
            //  BatchLine."Email CC" := Comm."Email CC";
            //  BatchLine."Email BCC" := Comm."Email BCC";
            exit;
        end;

        // Priority 2: Customer email as fallback
        if Cust.Get(BatchLine."Customer No.") then
            BatchLine."Email To" := Cust."E-Mail";
    end;

    local procedure GetOrCreateSalesInvoiceHeader(Batch: Record "GE Inst. Batch Header"; CustomerNo: Code[20]) SalesInvNo: Code[20]
    var
        SalesHdr: Record "Sales Header";
    begin
        // Find if already created for this customer in this batch
        SalesInvNo := FindExistingDraftInvoiceNo(Batch."No.", CustomerNo);
        if SalesInvNo <> '' then
            exit(SalesInvNo);

        SalesHdr.Init();
        SalesHdr."Document Type" := SalesHdr."Document Type"::Invoice;
        SalesHdr.Insert(true);

        SalesHdr.Validate("Sell-to Customer No.", CustomerNo);
        SalesHdr.Validate("Posting Date", Batch."Posting Date");
        SalesHdr.Validate("Document Date", Batch."Posting Date");

        // Optional: store property/unit in custom header fields or dimensions
        // SalesHdr.Validate("Shortcut Dimension 1 Code", ...);

        SalesHdr.Modify(true);
        exit(SalesHdr."No.");
    end;

    local procedure FindExistingDraftInvoiceNo(BatchNo: Code[20]; UnitNo: Code[20]) InvNo: Code[20]
    var
        L: Record "GE Inst. Batch Line";
    begin
        L.SetRange("Batch No.", BatchNo);
        L.SetRange("Unit No.", UnitNo);
        L.SetFilter("Sales Invoice No.", '<>%1', '');
        if L.FindFirst() then
            exit(L."Sales Invoice No.");
    end;

    local procedure CreateOrUpdateInvoiceLine(Setup: Record "GE Inst. Billing Setup"; SalesInvNo: Code[20]; BatchLine: Record "GE Inst. Batch Line")
    var
        SalesLine: Record "Sales Line";
        SalesHdr: Record "Sales Header";
        NextLineNo: Integer;
    begin
        SalesHdr.Get(SalesHdr."Document Type"::Invoice, SalesInvNo);

        // Add a new line per installment (simple and transparent)
        SalesLine.Reset();
        SalesLine.SetRange("Document Type", SalesLine."Document Type"::Invoice);
        SalesLine.SetRange("Document No.", SalesInvNo);
        // if SalesLine.FindLast() then
        //     NextLineNo := SalesLine."Line No." + 10000
        // else
        //     NextLineNo := 10000;

        SalesLine.Init();
        SalesLine."Document Type" := SalesLine."Document Type"::Invoice;
        SalesLine."Document No." := SalesInvNo;
        //SalesLine."Line No." := NextLineNo;);
        SalesLine."Line No." := BatchLine."Plan Line No.";
        SalesLine.Unit := BatchLine."Unit No.";
        SalesLine.Insert(true);
        SalesLine.Validate("No.", Setup."Installment Item No.");
        SalesLine.Validate(Unit, BatchLine."Unit No.");
        SalesLine.Validate(Quantity, 1);
        SalesLine.Validate("Unit Price", BatchLine.Amount);

        if Setup."Gen. Prod. Posting Group" <> '' then
            SalesLine.Validate("Gen. Prod. Posting Group", Setup."Gen. Prod. Posting Group");
        if Setup."VAT Prod. Posting Group" <> '' then
            SalesLine.Validate("VAT Prod. Posting Group", Setup."VAT Prod. Posting Group");

        SalesLine.Description := StrSubstNo('Installment Due %1 - Unit %2', Format(BatchLine."Due Date"), BatchLine."Unit No.");
        SalesLine.Modify(true);
    end;

    local procedure PostDistinctInvoicesAndSend(Batch: Record "GE Inst. Batch Header")
    var
        Line: Record "GE Inst. Batch Line";
        InvSet: Dictionary of [Code[20], Boolean];
        SalesHdr: Record "Sales Header";
        salesInvHdr: Record "Sales Invoice Header";
        InvoiceNo: Code[20];
    begin
        Clear(InvSet);

        Line.SetRange("Batch No.", Batch."No.");
        Line.SetRange(Status, Line.Status::Prepared);
        if Line.FindSet() then
            repeat
                // if Line."Sales Invoice No." <> '' then
                //     InvSet.AddOrSetValue(Line."Sales Invoice No.", true);
                if not InvSet.ContainsKey(Line."Sales Invoice No.") then
                    InvSet.Add(Line."Sales Invoice No.", true);

            until Line.Next() = 0;

        foreach InvoiceNo in InvSet.Keys() do begin
            SalesHdr.Get(SalesHdr."Document Type"::Invoice, InvoiceNo);
            //  PostOneInvoiceAndSend(Batch."No.", InvoiceNo);
            salesInvHdr.SetRange("Pre-Assigned No.", InvoiceNo);
            if salesInvHdr.FindFirst() then
                SendSalesInvoiceEmail(salesInvHdr);
        end;
    end;

    // local procedure PostOneInvoiceAndSend(BatchNo: Code[20]; SalesInvNo: Code[20])
    // var
    //     SalesHdr: Record "Sales Header";
    //     SalesPost: Codeunit "Sales-Post";
    //     PostedInvHdr: Record "Sales Invoice Header";
    //     PostedNo: Code[20];
    // begin
    //     SalesHdr.Get(SalesHdr."Document Type"::Invoice, SalesInvNo);

    //     // Post
    //     SalesPost.Run(SalesHdr); // Standard posting

    //     PostedNo := FindPostedInvoiceNoFromDraft(SalesInvNo);

    //     if PostedNo = '' then
    //         Error('Posted invoice not found for draft %1', SalesInvNo);

    //     // Send email with PDF
    //     SendPostedInvoiceEmail(PostedNo);

    //     // Update batch lines + payment plan lines
    //     // UpdateLinesAfterPostAndSend(BatchNo, SalesInvNo, PostedNo);
    // end;

    local procedure FindPostedInvoiceNoFromDraft(DraftNo: Code[20]) PostedNo: Code[20]
    var
        SIH: Record "Sales Invoice Header";
    begin
        SIH.SetRange("External Document No.", DraftNo);
        if SIH.FindLast() then
            exit(SIH."No.");
    end;

    // procedure SendPostedInvoiceEmail(PostedInvoiceNo: Code[20])
    // var
    //     SIH: Record "Sales Invoice Header";
    //     SIHRef: RecordRef;
    //     Email: Codeunit Email;
    //     EmailMsg: Codeunit "Email Message";
    //     OutStr: OutStream;
    //     InStr: InStream;
    //     TempBlob: Codeunit "Temp Blob";
    //     FileName: Text;
    //     ToAddr: Text;
    //     Subject: Text;
    //     Body: Text;
    //     Comm: Record Unit; // replace with your communication table
    //     Setup: Record "GE Inst. Billing Setup";
    //     ReportId: Integer;
    // begin
    //     // Get posted invoice
    //     //   SIH.Get(PostedInvoiceNo);

    //     // Setup
    //     Setup.Get('SETUP');
    //     ReportId := Setup."Invoice Report ID";
    //     if ReportId = 0 then
    //         ReportId := Report::"Standard Sales - Invoice";

    //     // Resolve email
    //     if Comm.Get(SIH."Sell-to Customer No.") then
    //         ToAddr := Comm."E-Mail"
    //     else
    //         ToAddr := SIH."Sell-to E-Mail";

    //     if ToAddr = '' then
    //         ToAddr := SIH."Sell-to E-Mail";
    //     //  Error('No email address found for customer %1', SIH."Sell-to Customer No.");

    //     Subject := Setup."Email Subject Template";
    //     if Subject = '' then
    //         Subject := StrSubstNo('Installment Invoice %1', SIH."No.");

    //     Body := GetBodyFromSetup(Setup);

    //     // ===============================
    //     // Convert Record → RecordRef
    //     // ===============================
    //     SIHRef.GetTable(SIH);

    //     // ===============================
    //     // Render PDF into TempBlob
    //     // ===============================
    //     TempBlob.CreateOutStream(OutStr);

    //     Report.SaveAs(
    //         ReportId,
    //         '',
    //         ReportFormat::Pdf,
    //         OutStr,
    //         SIHRef   // ✅ RecordRef REQUIRED
    //     );

    //     TempBlob.CreateInStream(InStr);

    //     FileName := StrSubstNo('Invoice_%1.pdf', SIH."No.");

    //     // ===============================
    //     // Email
    //     // ===============================
    //     EmailMsg.Create(ToAddr, Subject, Body, true);
    //     EmailMsg.AddAttachment(FileName, 'application/pdf', InStr);

    //     Email.Send(EmailMsg);
    // end;

    local procedure GetBodyFromSetup(Setup: Record "GE Inst. Billing Setup") Body: Text
    var
        InStr: InStream;
        Txt: Text;
    begin
        if not Setup."Email Body Template".HasValue then
            exit('Dear Customer,<br><br>Please find attached your installment invoice.<br><br>Regards,');

        Setup."Email Body Template".CreateInStream(InStr);
        InStr.ReadText(Txt);
        exit(Txt);
    end;

    local procedure UpdateLinesAfterPostAndSend(BatchNo: Code[20]; DraftNo: Code[20]; PostedNo: Code[20])
    var
        Line: Record "GE Inst. Batch Line";
        PayLine: Record "Payment Schedule Table";
    begin
        Line.SetRange("Batch No.", BatchNo);
        Line.SetRange("Sales Invoice No.", DraftNo);
        if Line.FindSet(true) then
            repeat
                Line."Posted Invoice No." := PostedNo;
                Line.Status := Line.Status::Sent;
                Line.Modify(true);
                ////    PayLine.SetRange("Line No.", Line."Plan Line No.");
                // if PayLine.FindFirst() then
                if PayLine.Get(Line."Plan No.", Line."Plan Line No.") then begin
                    //PayLine."Invoicing Status" := PayLine."Invoicing Status"::Sent;
                    PayLine.Closed := PayLine.Closed = true;
                    PayLine."Sales Invoice No." := PostedNo;
                    PayLine."Transaction Date" := today();
                    PayLine.Modify(true);
                end;
            until Line.Next() = 0;
    end;


    // procedure SendEmailsForDueInvoices()
    // var
    //     Email: Codeunit Email;
    //     EmailMsg: Codeunit "Email Message";
    //     PostedInvHdr: Record "Sales Invoice Header";
    //     Customer: Record Customer;
    // begin
    //     PostedInvHdr.Reset();
    //     // Apply your due-date filter if needed

    //     if PostedInvHdr.FindSet() then
    //         repeat
    //             if not Customer.Get(PostedInvHdr."Sell-to Customer No.") then
    //                 continue;

    //             if Customer."E-Mail" = '' then
    //                 continue; // never stop batch

    //             Clear(EmailMsg);

    //             EmailMsg.Create(
    //                 Customer."E-Mail",
    //                 StrSubstNo('Sales Invoice %1', PostedInvHdr."No."),
    //                 'Please find attached your invoice.'
    //             );

    //             // Always specify scenario
    //             Email.Send(
    //                 EmailMsg,
    //                 Enum::"Email Scenario"::"Sales Invoice"
    //             );

    //         until PostedInvHdr.Next() = 0;
    // end;

    procedure SendSalesInvoiceEmail(SalesInvHeader: Record "Sales Invoice Header")
    var
        Customer: Record Customer;
        EmailMsg: Codeunit "Email Message";
        Email: Codeunit Email;
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
        InStr: InStream;
        FileName: Text;
        RecRef: RecordRef;
        InvFiltered: Record "Sales Invoice Header";
    begin
        if not Customer.Get(SalesInvHeader."Sell-to Customer No.") then
            exit;

        if Customer."E-Mail" = '' then
            exit;

        InvFiltered.Reset();
        InvFiltered.SetRange("No.", SalesInvHeader."No.");

        RecRef.GetTable(InvFiltered);
        // Create PDF
        TempBlob.CreateOutStream(OutStr);
        Report.SaveAs(
            Report::"Sales Invoice New",
            '',
            ReportFormat::Pdf,
            OutStr,
            RecRef);

        TempBlob.CreateInStream(InStr);

        FileName := StrSubstNo('Invoice_%1.pdf', InvFiltered."No.");

        // Create Email
        EmailMsg.Create(
            Customer."E-Mail",
            StrSubstNo('Sales Invoice %1', InvFiltered."No."),
            GetEmailBody(InvFiltered),
            true);

        EmailMsg.AddAttachment(FileName, 'application/pdf', InStr);

        Email.Send(EmailMsg, Enum::"Email Scenario"::"Sales Invoice");
        Message('Sales Invoice %1 sent to %2', InvFiltered."No.", Customer."E-Mail");
    end;

    local procedure GetEmailBody(SalesInvHeader: Record "Sales Invoice Header"): Text
    begin
        exit(
          StrSubstNo(
            'Dear %1,<br><br>' +
            'Please find attached your sales invoice <b>%2</b> dated %3.<br><br>' +
            'Thank you for your business.<br><br>' +
            'Regards,<br>' +
            'Accounts Team',
            SalesInvHeader."Sell-to Customer Name",
            SalesInvHeader."No.",
            Format(SalesInvHeader."Posting Date")
          )
        );
    end;


    [TryFunction]
    procedure TryPostSingleInvoice(InvoiceNo: Code[20])
    begin
        PostSingleInvoice(InvoiceNo);
    end;

    var
        remainders: Record "Reminder Header";
}

