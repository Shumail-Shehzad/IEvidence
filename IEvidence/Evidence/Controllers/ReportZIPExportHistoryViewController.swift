
import UIKit

final class ReportZIPExportHistoryViewController: UIViewController {

    // MARK: - Properties

    var caseNumber: String = ""

    private var records: [ReportZIPExportRecord] = []
    private var filteredRecords: [ReportZIPExportRecord] = []

    private let tableView = UITableView(
        frame: .zero,
        style: .insetGrouped
    )

    private let emptyLabel = UILabel()

    private let searchController = UISearchController(
        searchResultsController: nil
    )

    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "ZIP Export History"
        view.backgroundColor = .systemGroupedBackground

        setupNavigationBar()
        setupSearchController()
        setupTableView()
        setupEmptyState()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadRecords()
    }

    // MARK: - Navigation Bar

    private func setupNavigationBar() {

        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Clear",
            style: .plain,
            target: self,
            action: #selector(clearAllHistory)
        )
    }

    // MARK: - Search Controller

    private func setupSearchController() {

        searchController.searchResultsUpdater = self
        searchController.obscuresBackgroundDuringPresentation = false

        searchController.searchBar.placeholder =
            "Search ZIP file, case or export type"

        navigationItem.searchController = searchController

        navigationItem.hidesSearchBarWhenScrolling = false

        definesPresentationContext = true
    }

    // MARK: - Setup Table View

    private func setupTableView() {

        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.delegate = self
        tableView.dataSource = self
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 85

        tableView.register(
            UITableViewCell.self,
            forCellReuseIdentifier: "ZIPExportHistoryCell"
        )

        view.addSubview(tableView)

        NSLayoutConstraint.activate([

            tableView.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor
            ),

            tableView.leadingAnchor.constraint(
                equalTo: view.leadingAnchor
            ),

            tableView.trailingAnchor.constraint(
                equalTo: view.trailingAnchor
            ),

            tableView.bottomAnchor.constraint(
                equalTo: view.bottomAnchor
            )
        ])
    }

    // MARK: - Empty State

    private func setupEmptyState() {

        emptyLabel.text = "No ZIP export history available."

        emptyLabel.font = .systemFont(
            ofSize: 16,
            weight: .medium
        )

        emptyLabel.textColor = .secondaryLabel
        emptyLabel.textAlignment = .center
        emptyLabel.numberOfLines = 0
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(emptyLabel)

        NSLayoutConstraint.activate([

            emptyLabel.centerXAnchor.constraint(
                equalTo: view.centerXAnchor
            ),

            emptyLabel.centerYAnchor.constraint(
                equalTo: view.centerYAnchor
            ),

            emptyLabel.leadingAnchor.constraint(
                greaterThanOrEqualTo: view.leadingAnchor,
                constant: 24
            ),

            emptyLabel.trailingAnchor.constraint(
                lessThanOrEqualTo: view.trailingAnchor,
                constant: -24
            )
        ])
    }

    // MARK: - Load Records

    private func loadRecords() {

        records = ReportZIPExportHistoryManager.shared.fetchRecords(
            forCase: caseNumber
        )

        filterRecords(searchText: searchController.searchBar.text ?? "")

        navigationItem.rightBarButtonItem?.isEnabled = !records.isEmpty
    }

    // MARK: - Filter Records

    private func filterRecords(searchText: String) {

        let searchText = searchText.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        if searchText.isEmpty {

            filteredRecords = records

        } else {

            filteredRecords = records.filter { record in

                record.zipFileName.localizedCaseInsensitiveContains(searchText) ||

                record.caseNumber.localizedCaseInsensitiveContains(searchText) ||

                record.exportType.localizedCaseInsensitiveContains(searchText)
            }
        }

        tableView.reloadData()

        tableView.isHidden = filteredRecords.isEmpty

        if records.isEmpty {

            emptyLabel.text = "No ZIP export history available."

        } else {

            emptyLabel.text = "No matching ZIP exports found."
        }

        emptyLabel.isHidden = !filteredRecords.isEmpty
    }

    // MARK: - Clear All History

    @objc private func clearAllHistory() {

        guard !records.isEmpty else {
            return
        }

        let alert = UIAlertController(
            title: "Clear All ZIP History?",
            message: "Are you sure you want to delete all ZIP export history records for this case? This action cannot be undone.",
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(
                title: "Cancel",
                style: .cancel
            )
        )

        alert.addAction(
            UIAlertAction(
                title: "Clear All",
                style: .destructive
            ) { [weak self] _ in

                guard let self = self else {
                    return
                }

                ReportZIPExportHistoryManager.shared.deleteHistory(
                    forCase: self.caseNumber
                )

                self.loadRecords()
            }
        )

        present(alert, animated: true)
    }

    // MARK: - Delete One Record

    private func deleteRecord(at indexPath: IndexPath) {

        let selectedRecord = filteredRecords[indexPath.row]

        let alert = UIAlertController(
            title: "Delete Export Record?",
            message: "Are you sure you want to delete this ZIP export history record?",
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(
                title: "Cancel",
                style: .cancel
            )
        )

        alert.addAction(
            UIAlertAction(
                title: "Delete",
                style: .destructive
            ) { [weak self] _ in

                guard let self = self else {
                    return
                }

                ReportZIPExportHistoryManager.shared.deleteRecord(
                    withID: selectedRecord.id
                )

                self.loadRecords()
            }
        )

        present(alert, animated: true)
    }

    // MARK: - Open Details

    private func openDetails(for record: ReportZIPExportRecord) {

        let detailsVC = ReportZIPExportHistoryDetailsViewController()

        detailsVC.record = record

        navigationController?.pushViewController(
            detailsVC,
            animated: true
        )
    }
}

// MARK: - UISearchResultsUpdating

extension ReportZIPExportHistoryViewController: UISearchResultsUpdating {

    func updateSearchResults(
        for searchController: UISearchController
    ) {

        filterRecords(
            searchText: searchController.searchBar.text ?? ""
        )
    }
}

// MARK: - UITableViewDataSource

extension ReportZIPExportHistoryViewController: UITableViewDataSource {

    func tableView(
        _ tableView: UITableView,
        numberOfRowsInSection section: Int
    ) -> Int {

        return filteredRecords.count
    }

    func tableView(
        _ tableView: UITableView,
        cellForRowAt indexPath: IndexPath
    ) -> UITableViewCell {

        let cell = tableView.dequeueReusableCell(
            withIdentifier: "ZIPExportHistoryCell",
            for: indexPath
        )

        let record = filteredRecords[indexPath.row]

        var content = cell.defaultContentConfiguration()

        content.text = record.zipFileName

        content.secondaryText = """
        Case: \(record.caseNumber)
        Reports: \(record.reportCount) • \(record.exportType)
        \(dateFormatter.string(from: record.exportDate))
        """

        content.image = UIImage(
            systemName: "doc.zipper"
        )

        content.imageProperties.tintColor = .systemBlue

        cell.contentConfiguration = content
        cell.accessoryType = .disclosureIndicator

        return cell
    }
}

// MARK: - UITableViewDelegate

extension ReportZIPExportHistoryViewController: UITableViewDelegate {

    func tableView(
        _ tableView: UITableView,
        didSelectRowAt indexPath: IndexPath
    ) {

        let selectedRecord = filteredRecords[indexPath.row]

        openDetails(for: selectedRecord)

        tableView.deselectRow(
            at: indexPath,
            animated: true
        )
    }

    // MARK: - Swipe to Delete

    func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {

        let deleteAction = UIContextualAction(
            style: .destructive,
            title: "Delete"
        ) { [weak self] _, _, completionHandler in

            guard let self = self else {
                completionHandler(false)
                return
            }

            self.deleteRecord(at: indexPath)

            completionHandler(true)
        }

        deleteAction.image = UIImage(
            systemName: "trash"
        )

        let configuration = UISwipeActionsConfiguration(
            actions: [deleteAction]
        )

        configuration.performsFirstActionWithFullSwipe = false

        return configuration
    }
}
