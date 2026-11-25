
import UIKit

class EvidenceVerificationHistoryViewController: UIViewController {

    // MARK: - Properties

    var caseNumber: String = ""

    private var verificationRecords: [ChainOfCustodyModel] = []
    private var filteredRecords: [ChainOfCustodyModel] = []

    private let tableView = UITableView()
    private let emptyLabel = UILabel()

    private let searchController = UISearchController(
        searchResultsController: nil
    )

    private let filterControl = UISegmentedControl(
        items: ["All", "Verified", "Failed"]
    )

    private var selectedFilterIndex = 0

    // MARK: - Statistics Properties

    private let statisticsStack = UIStackView()

    private let totalValueLabel = UILabel()
    private let verifiedValueLabel = UILabel()
    private let failedValueLabel = UILabel()
    private let successRateValueLabel = UILabel()

    private let totalCard = UIView()
    private let verifiedCard = UIView()
    private let failedCard = UIView()
    private let successRateCard = UIView()

    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .medium
        return formatter
    }()

    private var displayedRecords: [ChainOfCustodyModel] {
        return filteredRecords
    }

    // MARK: - View Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Verification History"

        setupExportMenu()

        view.backgroundColor = .systemGroupedBackground

        setupSearchController()
        setupUI()
        loadVerificationHistory()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadVerificationHistory()
    }

    // MARK: - Navigation Buttons

    private func setupExportMenu() {

        let historyAction = UIAction(
            title: "Export Verification History",
            image: UIImage(systemName: "doc.text")
        ) { [weak self] _ in
            self?.exportVerificationPDFTapped()
        }

        let statisticsAction = UIAction(
            title: "Export Statistics",
            image: UIImage(systemName: "chart.bar.doc.horizontal")
        ) { [weak self] _ in
            self?.exportStatisticsPDFTapped()
        }

        let menu = UIMenu(
            title: "Choose PDF Report",
            children: [
                historyAction,
                statisticsAction
            ]
        )

        let exportButton = UIBarButtonItem(
            title: "Export PDF",
            style: .plain,
            target: nil,
            action: nil
        )

        exportButton.menu = menu

        let reportsButton = UIBarButtonItem(
            image: UIImage(systemName: "folder"),
            style: .plain,
            target: self,
            action: #selector(openReportsTapped)
        )

        reportsButton.accessibilityLabel = "Verification Reports"

        navigationItem.rightBarButtonItems = [
            exportButton,
            reportsButton
        ]
    }

    // MARK: - Open Reports History

    @objc private func openReportsTapped() {

        let reportsController =
            EvidenceVerificationReportsViewController()

        reportsController.caseNumber = caseNumber

        navigationController?.pushViewController(
            reportsController,
            animated: true
        )
    }

    // MARK: - Search Controller

    private func setupSearchController() {

        searchController.searchResultsUpdater = self
        searchController.obscuresBackgroundDuringPresentation = false

        searchController.searchBar.placeholder =
            "Search ID, investigator or result"

        searchController.searchBar.searchBarStyle = .minimal

        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = false

        definesPresentationContext = true
    }

    // MARK: - Setup UI

    private func setupUI() {

        setupStatisticsUI()

        filterControl.translatesAutoresizingMaskIntoConstraints = false
        filterControl.selectedSegmentIndex = 0

        filterControl.addTarget(
            self,
            action: #selector(filterChanged),
            for: .valueChanged
        )

        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.delegate = self
        tableView.dataSource = self

        tableView.register(
            UITableViewCell.self,
            forCellReuseIdentifier: "VerificationCell"
        )

        tableView.backgroundColor = .clear
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 150
        tableView.separatorStyle = .singleLine

        emptyLabel.textAlignment = .center
        emptyLabel.numberOfLines = 0
        emptyLabel.font = .systemFont(ofSize: 16)
        emptyLabel.textColor = .secondaryLabel

        tableView.backgroundView = emptyLabel

        view.addSubview(statisticsStack)
        view.addSubview(filterControl)
        view.addSubview(tableView)

        NSLayoutConstraint.activate([

            statisticsStack.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor,
                constant: 12
            ),

            statisticsStack.leadingAnchor.constraint(
                equalTo: view.leadingAnchor,
                constant: 16
            ),

            statisticsStack.trailingAnchor.constraint(
                equalTo: view.trailingAnchor,
                constant: -16
            ),

            filterControl.topAnchor.constraint(
                equalTo: statisticsStack.bottomAnchor,
                constant: 16
            ),

            filterControl.leadingAnchor.constraint(
                equalTo: view.leadingAnchor,
                constant: 16
            ),

            filterControl.trailingAnchor.constraint(
                equalTo: view.trailingAnchor,
                constant: -16
            ),

            filterControl.heightAnchor.constraint(
                equalToConstant: 36
            ),

            tableView.topAnchor.constraint(
                equalTo: filterControl.bottomAnchor,
                constant: 12
            ),

            tableView.leadingAnchor.constraint(
                equalTo: view.leadingAnchor
            ),

            tableView.trailingAnchor.constraint(
                equalTo: view.trailingAnchor
            ),

            tableView.bottomAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.bottomAnchor
            )
        ])
    }

    // MARK: - Statistics UI

    private func setupStatisticsUI() {

        statisticsStack.translatesAutoresizingMaskIntoConstraints = false

        statisticsStack.axis = .vertical
        statisticsStack.spacing = 10
        statisticsStack.distribution = .fillEqually

        let firstRow = UIStackView()
        firstRow.axis = .horizontal
        firstRow.spacing = 10
        firstRow.distribution = .fillEqually

        let secondRow = UIStackView()
        secondRow.axis = .horizontal
        secondRow.spacing = 10
        secondRow.distribution = .fillEqually

        firstRow.addArrangedSubview(
            makeStatisticsCard(
                title: "Total Records",
                valueLabel: totalValueLabel,
                symbol: "doc.text.fill",
                color: .systemBlue
            )
        )

        firstRow.addArrangedSubview(
            makeStatisticsCard(
                title: "Verified",
                valueLabel: verifiedValueLabel,
                symbol: "checkmark.shield.fill",
                color: .systemGreen
            )
        )

        secondRow.addArrangedSubview(
            makeStatisticsCard(
                title: "Failed",
                valueLabel: failedValueLabel,
                symbol: "exclamationmark.shield.fill",
                color: .systemRed
            )
        )

        secondRow.addArrangedSubview(
            makeStatisticsCard(
                title: "Success Rate",
                valueLabel: successRateValueLabel,
                symbol: "chart.pie.fill",
                color: .systemPurple
            )
        )

        statisticsStack.addArrangedSubview(firstRow)
        statisticsStack.addArrangedSubview(secondRow)

        NSLayoutConstraint.activate([

            firstRow.heightAnchor.constraint(
                equalToConstant: 85
            ),

            secondRow.heightAnchor.constraint(
                equalToConstant: 85
            )
        ])
    }

    // MARK: - Statistics Card

    private func makeStatisticsCard(
        title: String,
        valueLabel: UILabel,
        symbol: String,
        color: UIColor
    ) -> UIView {

        let card = UIView()
        card.backgroundColor = .secondarySystemGroupedBackground
        card.layer.cornerRadius = 12
        card.layer.borderWidth = 0.5
        card.layer.borderColor = UIColor.separator.cgColor

        let iconView = UIImageView(
            image: UIImage(systemName: symbol)
        )

        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.tintColor = color
        iconView.contentMode = .scaleAspectFit

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = title
        titleLabel.font = .systemFont(
            ofSize: 12,
            weight: .medium
        )
        titleLabel.textColor = .secondaryLabel
        titleLabel.numberOfLines = 1

        valueLabel.translatesAutoresizingMaskIntoConstraints = false
        valueLabel.text = "0"
        valueLabel.font = .systemFont(
            ofSize: 23,
            weight: .bold
        )
        valueLabel.textColor = .label
        valueLabel.adjustsFontSizeToFitWidth = true
        valueLabel.minimumScaleFactor = 0.7

        card.addSubview(iconView)
        card.addSubview(titleLabel)
        card.addSubview(valueLabel)

        NSLayoutConstraint.activate([

            iconView.leadingAnchor.constraint(
                equalTo: card.leadingAnchor,
                constant: 12
            ),

            iconView.topAnchor.constraint(
                equalTo: card.topAnchor,
                constant: 12
            ),

            iconView.widthAnchor.constraint(
                equalToConstant: 18
            ),

            iconView.heightAnchor.constraint(
                equalToConstant: 18
            ),

            titleLabel.leadingAnchor.constraint(
                equalTo: iconView.trailingAnchor,
                constant: 6
            ),

            titleLabel.centerYAnchor.constraint(
                equalTo: iconView.centerYAnchor
            ),

            titleLabel.trailingAnchor.constraint(
                equalTo: card.trailingAnchor,
                constant: -8
            ),

            valueLabel.leadingAnchor.constraint(
                equalTo: card.leadingAnchor,
                constant: 12
            ),

            valueLabel.trailingAnchor.constraint(
                equalTo: card.trailingAnchor,
                constant: -8
            ),

            valueLabel.topAnchor.constraint(
                equalTo: iconView.bottomAnchor,
                constant: 7
            )
        ])

        return card
    }

    // MARK: - Update Statistics

    private func updateStatistics() {

        let total = verificationRecords.count

        let verified = verificationRecords.filter {
            $0.action == "Evidence Integrity Verified"
        }.count

        let failed = verificationRecords.filter {
            $0.action == "Evidence Integrity Verification Failed"
        }.count

        let successRate: Double

        if total > 0 {
            successRate = (Double(verified) / Double(total)) * 100
        } else {
            successRate = 0
        }

        totalValueLabel.text = "\(total)"
        verifiedValueLabel.text = "\(verified)"
        failedValueLabel.text = "\(failed)"

        successRateValueLabel.text = String(
            format: "%.1f%%",
            successRate
        )
    }

    // MARK: - Load Verification History

    private func loadVerificationHistory() {

        let allRecords = ChainOfCustodyStorage.shared
            .fetchRecords(forCaseNumber: caseNumber)

        verificationRecords = allRecords
            .filter {
                $0.action == "Evidence Integrity Verified" ||
                $0.action == "Evidence Integrity Verification Failed"
            }
            .sorted {
                $0.date > $1.date
            }

        updateStatistics()

        filterVerificationRecords(
            searchText: searchController.searchBar.text ?? ""
        )
    }

    // MARK: - Filter Verification Records

    private func filterVerificationRecords(searchText: String) {

        let query = searchText.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        filteredRecords = verificationRecords.filter { record in

            let matchesFilter: Bool

            switch selectedFilterIndex {

            case 1:
                matchesFilter =
                    record.action == "Evidence Integrity Verified"

            case 2:
                matchesFilter =
                    record.action == "Evidence Integrity Verification Failed"

            default:
                matchesFilter = true
            }

            let matchesSearch: Bool

            if query.isEmpty {
                matchesSearch = true
            } else {

                matchesSearch =
                    record.evidenceID.uuidString.localizedCaseInsensitiveContains(query) ||
                    record.performedBy.localizedCaseInsensitiveContains(query) ||
                    record.action.localizedCaseInsensitiveContains(query) ||
                    record.details.localizedCaseInsensitiveContains(query) ||
                    record.caseNumber.localizedCaseInsensitiveContains(query)
            }

            return matchesFilter && matchesSearch
        }

        updateEmptyState()
        tableView.reloadData()
    }

    // MARK: - Filter Changed

    @objc private func filterChanged() {

        selectedFilterIndex = filterControl.selectedSegmentIndex

        filterVerificationRecords(
            searchText: searchController.searchBar.text ?? ""
        )
    }

    // MARK: - Empty State

    private func updateEmptyState() {

        if displayedRecords.isEmpty {

            let query = (searchController.searchBar.text ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)

            if !query.isEmpty {

                emptyLabel.text = """
                No Matching Records

                Try searching with another
                Evidence ID or investigator name.
                """

            } else if selectedFilterIndex == 1 {

                emptyLabel.text = """
                No Verified Records

                No successful integrity verification
                records were found.
                """

            } else if selectedFilterIndex == 2 {

                emptyLabel.text = """
                No Failed Records

                No failed integrity verification
                records were found.
                """

            } else {

                emptyLabel.text = """
                No Verification History

                Evidence integrity verification records
                will appear here after verification.
                """
            }

            emptyLabel.isHidden = false

        } else {
            emptyLabel.isHidden = true
        }
    }

    // MARK: - Show Record Details

    private func showRecordDetails(
        for record: ChainOfCustodyModel
    ) {

        let alert = UIAlertController(
            title: record.action == "Evidence Integrity Verified"
                ? "Integrity Verified"
                : "Integrity Verification Failed",

            message: """

            Evidence ID:

            \(record.evidenceID.uuidString)


            Case Number:

            \(record.caseNumber)


            Result:

            \(record.action)


            Performed By:

            \(record.performedBy)


            Date:

            \(dateFormatter.string(from: record.date))


            Details:

            \(record.details)

            """,

            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(title: "Close", style: .default)
        )

        present(alert, animated: true)
    }

    // MARK: - Export Verification History PDF

    private func exportVerificationPDFTapped() {

        authenticateForExport { [weak self] in

            guard let self = self else { return }

            guard let fileURL =
                EvidenceVerificationReportGenerator.shared.generateReport(
                    caseNumber: self.caseNumber,
                    records: self.verificationRecords
                ) else {

                self.showExportAlert(
                    title: "Export Failed",
                    message: "The verification history PDF could not be generated."
                )

                return
            }

            self.openPDFPreview(fileURL)
        }
    }

    // MARK: - Export Statistics PDF

    private func exportStatisticsPDFTapped() {

        authenticateForExport { [weak self] in

            guard let self = self else { return }

            let total = self.verificationRecords.count

            let verified = self.verificationRecords.filter {
                $0.action == "Evidence Integrity Verified"
            }.count

            let failed = self.verificationRecords.filter {
                $0.action == "Evidence Integrity Verification Failed"
            }.count

            let successRate: Double

            if total > 0 {
                successRate = (Double(verified) / Double(total)) * 100
            } else {
                successRate = 0
            }

            guard let fileURL =
                EvidenceVerificationStatisticsReportGenerator.shared.generateReport(
                    caseNumber: self.caseNumber,
                    totalRecords: total,
                    verifiedRecords: verified,
                    failedRecords: failed,
                    successRate: successRate
                ) else {

                self.showExportAlert(
                    title: "Export Failed",
                    message: "The verification statistics PDF could not be generated."
                )

                return
            }

            self.openPDFPreview(fileURL)
        }
    }

    // MARK: - Biometric Authentication

    private func authenticateForExport(
        completion: @escaping () -> Void
    ) {

        BiometricAuth.shared.authenticate { [weak self] success, error in

            DispatchQueue.main.async {

                guard let self = self else { return }

                guard success else {

                    self.showExportAlert(
                        title: "Authentication Failed",
                        message: error ?? "Authentication is required to export this report."
                    )

                    return
                }

                completion()
            }
        }
    }

    // MARK: - Open PDF Preview

    private func openPDFPreview(_ fileURL: URL) {

        let previewController =
            EvidenceVerificationPDFPreviewViewController()

        previewController.pdfURL = fileURL

        navigationController?.pushViewController(
            previewController,
            animated: true
        )
    }

    // MARK: - Export Alert

    private func showExportAlert(
        title: String,
        message: String
    ) {

        let alert = UIAlertController(
            title: title,
            message: message,
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(title: "OK", style: .default)
        )

        present(alert, animated: true)
    }
}

// MARK: - Search Results Updating

extension EvidenceVerificationHistoryViewController:
    UISearchResultsUpdating {

    func updateSearchResults(
        for searchController: UISearchController
    ) {

        filterVerificationRecords(
            searchText: searchController.searchBar.text ?? ""
        )
    }
}

// MARK: - Table View Data Source and Delegate

extension EvidenceVerificationHistoryViewController:
    UITableViewDataSource,
    UITableViewDelegate {

    func tableView(
        _ tableView: UITableView,
        numberOfRowsInSection section: Int
    ) -> Int {

        return displayedRecords.count
    }

    func tableView(
        _ tableView: UITableView,
        cellForRowAt indexPath: IndexPath
    ) -> UITableViewCell {

        let cell = tableView.dequeueReusableCell(
            withIdentifier: "VerificationCell",
            for: indexPath
        )

        let record = displayedRecords[indexPath.row]

        var content = cell.defaultContentConfiguration()

        let isVerified =
            record.action == "Evidence Integrity Verified"

        content.image = UIImage(
            systemName: isVerified
                ? "checkmark.shield.fill"
                : "exclamationmark.shield.fill"
        )

        content.imageProperties.tintColor =
            isVerified ? .systemGreen : .systemRed

        content.imageProperties.preferredSymbolConfiguration =
            UIImage.SymbolConfiguration(
                pointSize: 27,
                weight: .medium
            )

        content.text = isVerified
            ? "Integrity Verified"
            : "Verification Failed"

        content.textProperties.font = .systemFont(
            ofSize: 16,
            weight: .semibold
        )

        content.secondaryText = """

        Evidence ID: \(record.evidenceID.uuidString)

        Date: \(dateFormatter.string(from: record.date))

        Performed By: \(record.performedBy)

        \(record.details)
        """

        content.secondaryTextProperties.font = .systemFont(
            ofSize: 12
        )

        content.secondaryTextProperties.color = .secondaryLabel
        content.secondaryTextProperties.numberOfLines = 0

        cell.contentConfiguration = content
        cell.accessoryType = .disclosureIndicator
        cell.backgroundColor = .clear

        return cell
    }

    // MARK: - Select Record

    func tableView(
        _ tableView: UITableView,
        didSelectRowAt indexPath: IndexPath
    ) {

        tableView.deselectRow(
            at: indexPath,
            animated: true
        )

        let selectedRecord = displayedRecords[indexPath.row]

        showRecordDetails(for: selectedRecord)
    }
}
