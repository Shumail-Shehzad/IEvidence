
import UIKit

final class BlockchainHistoryViewController: UIViewController {

    // MARK: - Properties

    var evidence: EvidenceModel!

    private let tableView = UITableView()

    private var historyRecords: [ChainOfCustodyModel] = []

    // MARK: - View Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Blockchain History"
        view.backgroundColor = .systemBackground

        setupTableView()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        loadHistory()
    }

    // MARK: - Table View Setup

    private func setupTableView() {

        tableView.translatesAutoresizingMaskIntoConstraints = false

        tableView.delegate = self
        tableView.dataSource = self

        tableView.register(
            UITableViewCell.self,
            forCellReuseIdentifier: "BlockchainHistoryCell"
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
                message: """
                Evidence Not Available

                Unable to load blockchain history.
                """
            )

            tableView.reloadData()
            return
        }

        historyRecords = ChainOfCustodyStorage.shared
            .fetchRecords(for: evidence.id)
            .filter {
                $0.action.localizedCaseInsensitiveContains("blockchain")
            }
            .sorted {
                $0.date > $1.date
            }

        if historyRecords.isEmpty {

            showEmptyState(
                message: """
                No Blockchain History

                Blockchain-related events will appear here when recorded.
                """
            )

        } else {

            tableView.backgroundView = nil
        }

        tableView.reloadData()
    }

    // MARK: - Empty State

    private func showEmptyState(message: String) {

        let container = UIView()

        let emptyLabel = UILabel()

        emptyLabel.text = message
        emptyLabel.textAlignment = .center
        emptyLabel.numberOfLines = 0
        emptyLabel.textColor = .secondaryLabel
        emptyLabel.font = .systemFont(ofSize: 16)

        emptyLabel.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(emptyLabel)

        NSLayoutConstraint.activate([

            emptyLabel.leadingAnchor.constraint(
                equalTo: container.leadingAnchor,
                constant: 30
            ),

            emptyLabel.trailingAnchor.constraint(
                equalTo: container.trailingAnchor,
                constant: -30
            ),

            emptyLabel.centerYAnchor.constraint(
                equalTo: container.centerYAnchor
            )
        ])

        tableView.backgroundView = container
    }
}

// MARK: - Table View Data Source and Delegate

extension BlockchainHistoryViewController:
    UITableViewDelegate,
    UITableViewDataSource {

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
            withIdentifier: "BlockchainHistoryCell",
            for: indexPath
        )

        let record = historyRecords[indexPath.row]

        var content = cell.defaultContentConfiguration()

        content.text = record.action

        content.secondaryText = """

        Date: \(record.date.formatted(
            date: .abbreviated,
            time: .shortened
        ))

        Performed By: \(record.performedBy)

        \(record.details)

        """

        content.secondaryTextProperties.numberOfLines = 0

        cell.contentConfiguration = content
        cell.selectionStyle = .none

        return cell
    }
}
