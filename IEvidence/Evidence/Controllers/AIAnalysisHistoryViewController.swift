
import UIKit

final class AIAnalysisHistoryViewController: UIViewController {

    // MARK: - Properties

    var evidence: EvidenceModel!

    private let tableView = UITableView()

    private var historyRecords: [ChainOfCustodyModel] = []

    private let dateFormatter: DateFormatter = {

        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short

        return formatter
    }()

    // MARK: - View Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "AI Analysis History"
        view.backgroundColor = .systemGroupedBackground

        setupTableView()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        loadHistory()
    }

    // MARK: - Table View Setup

    private func setupTableView() {

        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.dataSource = self
        tableView.delegate = self

        tableView.register(
            UITableViewCell.self,
            forCellReuseIdentifier: "AIHistoryCell"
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

    // MARK: - Load History

    private func loadHistory() {

        guard let evidence = evidence else {

            historyRecords = []

            showEmptyState(
                message: "Evidence Not Available\n\nUnable to load AI analysis history."
            )

            tableView.reloadData()
            return
        }

        historyRecords = ChainOfCustodyStorage.shared
            .fetchRecords(for: evidence.id)
            .filter {
                $0.action == "AI Analysis Requested"
            }

        if historyRecords.isEmpty {

            showEmptyState(
                message: "No AI Analysis History\n\nYour AI analysis requests will appear here."
            )

        } else {

            tableView.backgroundView = nil
        }

        tableView.reloadData()
    }

    // MARK: - Empty State

    private func showEmptyState(message: String) {

        let emptyLabel = UILabel()

        emptyLabel.text = message
        emptyLabel.textAlignment = .center
        emptyLabel.numberOfLines = 0
        emptyLabel.textColor = .secondaryLabel
        emptyLabel.font = .systemFont(ofSize: 16)
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false

        let backgroundView = UIView()

        backgroundView.addSubview(emptyLabel)

        NSLayoutConstraint.activate([

            emptyLabel.leadingAnchor.constraint(
                equalTo: backgroundView.leadingAnchor,
                constant: 30
            ),

            emptyLabel.trailingAnchor.constraint(
                equalTo: backgroundView.trailingAnchor,
                constant: -30
            ),

            emptyLabel.centerYAnchor.constraint(
                equalTo: backgroundView.centerYAnchor
            )
        ])

        tableView.backgroundView = backgroundView
    }
}

// MARK: - Table View Data Source and Delegate

extension AIAnalysisHistoryViewController:
    UITableViewDataSource,
    UITableViewDelegate {

    func tableView(
        _ tableView: UITableView,
        numberOfRowsInSection section: Int
    ) -> Int {

        return historyRecords.count
    }

    func tableView(
        _ tableView: UITableView,
        cellForRowAt indexPath: IndexPath
    ) -> UITableViewCell {

        let cell = tableView.dequeueReusableCell(
            withIdentifier: "AIHistoryCell",
            for: indexPath
        )

        let record = historyRecords[indexPath.row]

        var content = cell.defaultContentConfiguration()

        content.text = record.action

        content.secondaryText = """

        \(dateFormatter.string(from: record.date))

        \(record.details)

        Performed By: \(record.performedBy)

        """

        content.secondaryTextProperties.numberOfLines = 0

        cell.contentConfiguration = content
        cell.selectionStyle = .none

        return cell
    }
}
